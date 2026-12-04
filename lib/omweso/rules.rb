# Rules — Rules subsystem
# Responsibility: Decides what the rules allow. It reads the Game and its Board but never
# changes them.
#
# Reason strings (must match exactly):
#   "the game is not being set up"
#   "it is not <Side>'s turn to arrange"
#   "an arrangement needs exactly 16 counts"
#   "counts must be whole numbers of 0 or more"
#   "counts must total exactly 32 Seeds"
#   "the game is not active"
#   "that pit belongs to <Owner>"
#   "the pit must contain at least 2 Seeds"
# Game result (Hash): { outcome: :won / :annulled, winner: Side or nil, reason: String }
#   :won reason      -> "<Loser> has no pit with at least 2 Seeds"
#   :annulled reason -> "the Move could not be completed"
class Rules
  # Stores nothing.
  # Called by: MatchController.
  def initialize
  end

  # Returns :north or :south at random (Rule 6).
  # Called by: MatchController (UC-M1).
  def choose_starter
    [:north, :south].sample
  end

  # Checks that the game is being set up, that it is this side's turn to arrange, and that
  # counts holds 16 whole numbers of 0 or more totalling 32 (Rule 7). Returns the reason
  # for the first failed check, or nil if valid. Never applies the counts.
  # Called by: MatchController (UC-M6, UC-V2).
  def check_arrangement(game, side, counts)
    return 'the game is not being set up' unless game.phase == :preparing
    return "it is not #{side.to_s.capitalize}'s turn to arrange" unless game.next_arranger == side
    return 'an arrangement needs exactly 16 counts' unless counts.is_a?(Array) && counts.length == 16
    return 'counts must be whole numbers of 0 or more' unless counts.all? { |count| count.is_a?(Integer) && count >= 0 }
    return 'counts must total exactly 32 Seeds' unless counts.sum == 32

    nil
  end

  # Checks that the game is active, that the pit belongs to the current side, and that it
  # holds at least 2 Seeds (Rule 9). Returns the reason for the first failed check, or nil.
  # Called by: MatchController (UC-M3, UC-M7).
  def check_move(game, pit)
    return 'the game is not active' unless game.phase == :active

    owner = game.board.owner(pit)
    unless owner == game.current_side
      return "that pit belongs to #{owner.to_s.capitalize}"
    end

    return 'the pit must contain at least 2 Seeds' if game.board.seed_count(pit) < 2

    nil
  end

  # Returns the directions allowed for a lap of held Seeds from origin (Rules 16-18).
  # :normal is always allowed. :reverse is added only if the current side has finished its
  # first Move, origin is one of its four leftmost pits, and a reverse lap would end in a
  # Capture (tested with board.predict_landing()).
  # Called by: MatchController (UC-M3, UC-M5, UC-M7).
  def legal_directions(game, origin, held)
    directions = [:normal]
    side = game.current_side

    if game.first_move_done?(side) && reverse_origin?(side, origin)
      prediction = game.board.predict_landing(origin, held, :reverse)
      if capture_at?(game.board, prediction[:pit], prediction[:occupied])
        directions << :reverse
      end
    end

    directions
  end

  # Decides what follows a sown lap (Rules 13-15, 18, 20). Returns :annul if the sowing
  # state repeated or this was the Move's 1,000th lap; otherwise :capture, :relay or :end_move.
  # The landing pit was already occupied if board.seed_count(lap[:landing]) > 1.
  # Called by: MatchController (UC-M3, UC-M8).
  def resolve_lap(game, lap, repeated)
    move = game.active_move
    return :annul if repeated || move.info[:laps].length >= 1000

    board = game.board
    landing = lap[:landing]
    occupied = board.seed_count(landing) > 1

    return :capture if game.first_move_done?(game.current_side) && capture_at?(board, landing, occupied)
    return :relay if occupied

    :end_move
  end

  # Decides whether the game is over (Rules 19, 20). If annulled, returns an annulled
  # result with no winner. Otherwise returns a won result for the current side if the
  # opponent has no pit with two or more Seeds, or nil if play continues.
  # Called by: MatchController (UC-M3, UC-M9).
  def determine_game_result(game, annulled)
    if annulled
      return {
        outcome: :annulled,
        winner: nil,
        reason: 'the Move could not be completed'
      }
    end

    opponent = game.current_side == :north ? :south : :north
    unless game.board.has_playable_pit?(opponent)
      return {
        outcome: :won,
        winner: game.current_side,
        reason: "#{opponent.to_s.capitalize} has no pit with at least 2 Seeds"
      }
    end

    nil
  end

  private

  # True if a lap ending at landing captures: the landing pit was already occupied, it is
  # in an inner row, and both opposing pits hold Seeds (Rule 13).
  # Called by: Rules itself (UC-M7, UC-M8).
  def capture_at?(board, landing, occupied)
    return false unless occupied
    return false unless %w[b c].include?(landing[0])

    board.opposing_pits(landing).all? { |pit| board.seed_count(pit) > 0 }
  end

  # True if origin is one of the side's four leftmost pits: a7, a8, b7, b8 for North, or
  # c1, c2, d1, d2 for South (Rule 16).
  # Called by: Rules itself, from legal_directions.
  def reverse_origin?(side, origin)
    if side == :north
      %w[a7 a8 b7 b8].include?(origin)
    else
      %w[c1 c2 d1 d2].include?(origin)
    end
  end
end
