require_relative 'rules'
require_relative 'board'
require_relative 'game'

# MatchController — Board subsystem (the View's only entry point to the Model)
# Responsibility: Receives commands and display requests from the View. Coordinates the
# Game, Board and Move, and asks Rules to judge arrangements and moves.
#
# Command response (Hash), returned by start_game, submit_arrangement, make_move, submit_direction:
#   :kind       — :approved, :rejected, :direction_choice_required or :completed (always)
#   :starter    — Side, only when start_game approves
#   :reason     — String, only when :rejected
#   :origin, :directions — only when :direction_choice_required
# Board state (Hash): { counts: Integer[][] (rows a-d), phase: Phase, current_side: Side or nil }
#
# Reason strings checked here (must match exactly):
#   start_game:         "a game is already in progress"
#   submit_arrangement / make_move: "no game has been started"
#   make_move:          "finish the current Move by choosing a direction"
#   make_move:          "<label> is not a pit"
#   submit_direction:   "no direction choice is pending"
#   submit_direction:   "that direction is not allowed for this lap"
#
# Nothing returned to the View is a Model object: always new Hashes / Arrays.
class MatchController
  # rules: Rules  — the rule judge used for this match and subsequent matches
  # game: Game?   — the current game, or nil before start

  # Creates the Rules object. There is no game until start_game() is called.
  # Called by: the entry script.
  def initialize
    @rules = Rules.new
    @game = nil
  end

  # Rejects if a game is already being set up or played. Otherwise asks
  # rules.choose_starter() unless restoring with a saved starter. Creates a new Board
  # and a new Game(board, starter), and returns an approval naming the starter.
  # Called by: PlayerInteraction (UC-M1, UC-V1) and GameRecord.
  def start_game(starter: nil)
    return reject('a game is already in progress') if @game && @game.phase != :ended

    starter = @rules.choose_starter if starter.nil?
    raise ArgumentError, 'starter must be north or south' unless [:north, :south].include?(starter)

    board = Board.new
    @game = Game.new(board, starter)
    { kind: :approved, starter: starter }
  end

  # Returns the side whose Arrangement is due, from game.next_arranger(), or nil if there
  # is no game or both Arrangements are approved.
  # Called by: PlayerInteraction (UC-V1).
  def next_arranger
    @game&.next_arranger
  end

  # Rejects if there is no game. Otherwise asks rules.check_arrangement(game, side, counts).
  # A reason -> rejection, nothing changes. Otherwise board.apply_arrangement(side, counts),
  # game.approve_arrangement(), and returns an approval.
  # Called by: PlayerInteraction (UC-M1, UC-V2).
  def submit_arrangement(side, counts)
    return reject('no game has been started') if @game.nil?

    reason = @rules.check_arrangement(@game, side, counts)
    return reject(reason) if reason

    @game.board.apply_arrangement(side, counts)
    @game.approve_arrangement
    { kind: :approved }
  end

  # Rejects if there is no game, if a Move is waiting for a direction (game.active_move()
  # is not nil), or if pit_label is not a1-d8 (either case). Otherwise asks
  # rules.check_move(game, pit) (pit = label trimmed and lower-cased); a reason -> rejection.
  # If playable: game.begin_move(pit), board.lift(pit), prepare_lap(), run_move().
  # Returns a direction-choice request or a completed response.
  # Called by: PlayerInteraction (UC-M3, UC-V3).
  def make_move(pit_label)
    return reject('no game has been started') if @game.nil?
    return reject('finish the current Move by choosing a direction') unless @game.active_move.nil?

    pit = pit_label.to_s.strip.downcase
    return reject("#{pit_label} is not a pit") unless pit.match?(/\A[a-d][1-8]\z/)

    reason = @rules.check_move(@game, pit)
    return reject(reason) if reason

    move = @game.begin_move(pit)
    held = @game.board.lift(pit)
    prepare_lap(move, pit, held, :starting)
    run_move(move, nil)
  end

  # Continues a Move waiting for a direction choice (game.active_move(), move.pending_lap()).
  # Rejects if no game, no active Move, no lap offering two directions, or direction is not
  # one of those two; a rejection changes nothing. Otherwise run_move(move, direction).
  # Called by: PlayerInteraction (UC-M3, UC-V3).
  def submit_direction(direction)
    move = @game&.active_move
    lap = move&.pending_lap
    return reject('no direction choice is pending') if lap.nil? || lap[:directions].size < 2
    return reject('that direction is not allowed for this lap') unless lap[:directions].include?(direction)

    run_move(move, direction)
  end

  # Returns nil if there is no game. Otherwise a new board-state Hash: the 32 counts as four
  # rows of eight (board.display_counts()), the phase, and the side to move while active.
  # Called by: Presentation (UC-V4).
  def board_state
    return nil if @game.nil?

    phase = @game.phase
    {
      counts: @game.board.display_counts.map(&:dup),
      phase: phase,
      current_side: phase == :active ? @game.current_side : nil
    }
  end

  # Returns a copy of the last completed Move (game.latest_completed_move().info()), or nil.
  # A Move waiting for a direction choice is not reported.
  # Called by: Presentation (UC-V5).
  def last_completed_move_info
    @game&.latest_completed_move&.info
  end

  # Returns a copy of the game result (outcome, winner, reason), or nil while the game continues.
  # Called by: Presentation (UC-V5, UC-V6), and PlayerInteraction from run.
  def game_result
    @game&.result&.transform_values(&:dup)
  end

  private

  # Plans the next Sowing Lap once its Seeds have been lifted: asks
  # rules.legal_directions(game, origin, held), then move.plan_lap() with
  # { origin:, held:, kind:, directions: }. Nothing is sown.
  # Called by: MatchController, from make_move and run_move (UC-M3).
  def prepare_lap(move, origin, held, kind)
    directions = @rules.legal_directions(@game, origin, held)
    move.plan_lap({ origin: origin, held: held, kind: kind, directions: directions })
  end

  # Carries out the Move Execution Procedure (design doc, "Move Execution Procedure"):
  #  1. move.pending_lap(); if two directions and none given -> return direction-choice request.
  #  2. move.take_pending_lap(); use the given direction or the only allowed one.
  #  3. move.remember_state([counts, held, origin, direction]); board.sow(); move.record_lap().
  #  4. rules.resolve_lap(game, lap, repeated) -> :annul / :capture / :relay / :end_move.
  #  5. Capture: lift both board.opposing_pits(landing), move.record_capture(),
  #     prepare_lap(from capturing lap's origin, :resow). Relay: board.lift(landing),
  #     prepare_lap(from landing, :relay). Back to step 1.
  #  6. Annul / end: rules.determine_game_result(game, decision == :annul),
  #     game.complete_move(result); return a completed response.
  # Called by: MatchController, from make_move and submit_direction (UC-M3).
  def run_move(move, direction)
    loop do
      # 1. Read the saved lap; stop and ask if it offers two directions and none was given.
      lap = move.pending_lap
      if lap[:directions].size == 2 && direction.nil?
        return { kind: :direction_choice_required, origin: lap[:origin], directions: lap[:directions].dup }
      end

      # 2. Take the lap. A two-direction lap only gets here with the Player's direction;
      #    that choice applies to this lap only, so it is cleared for the next one.
      lap = move.take_pending_lap
      explicit_choice = lap[:directions].size == 2
      chosen = explicit_choice ? direction : lap[:directions].first
      direction = nil

      # 3. Sow the lap, recording its starting state first (Rule 20).
      board = @game.board
      repeated = move.remember_state([board.display_counts, lap[:held], lap[:origin], chosen])
      landing = board.sow(lap[:origin], lap[:held], chosen)
      sown = { origin: lap[:origin], landing: landing, held: lap[:held], direction: chosen,
               kind: lap[:kind], explicit_choice: explicit_choice, capture: nil }
      move.record_lap(sown)

      # 4. Ask Rules what follows, then 5. capture / relay, or 6. finish the Move.
      decision = @rules.resolve_lap(@game, sown, repeated)
      case decision
      when :capture
        captured = board.opposing_pits(landing).sum { |pit| board.lift(pit) }
        move.record_capture({ column: landing[1].to_i, held: captured, origin: sown[:origin] })
        prepare_lap(move, sown[:origin], captured, :resow)
      when :relay
        prepare_lap(move, landing, board.lift(landing), :relay)
      else # :annul or :end_move
        result = @rules.determine_game_result(@game, decision == :annul)
        @game.complete_move(result)
        return { kind: :completed }
      end
    end
  end

  # Builds a rejection response with one of the design's reason strings.
  def reject(reason)
    { kind: :rejected, reason: reason }
  end
end
