require_relative 'move'

# Game — Board subsystem
# Responsibility: Holds the state of one match (the phase, whose turn it is, the
# Arrangements and first Moves, the current and last Move, and the result) and changes it
# when MatchController tells it to. It never checks rules.
class Game
  # board: Board                              — the board for this match
  # starter: Side                             — the randomly selected side that arranges and moves first
  # current_side: Side                        — the side taking the current turn once play is active
  # phase: Phase                              — :preparing, :active or :ended
  # arrangements_approved: Integer            — number of accepted arrangements, 0 to 2
  # first_move_done: Hash<Side, Boolean>      — whether each side has completed its first move
  # active_move: Move?                        — the move being processed or waiting for a direction
  # latest_completed_move: Move?              — the latest finished move retained for display
  # result: Hash?                             — the terminal outcome, or nil while the match continues

  # Stores the board and the starter. Starts in :preparing with the starter to act, no
  # Arrangements approved, no first Moves made, and no Move or result.
  # Called by: MatchController (UC-M1).
  def initialize(board, starter)
    @board = board
    @starter = starter
    @current_side = starter
    @phase = :preparing
    @arrangements_approved = 0
    @first_move_done = { north: false, south: false }
    @active_move = nil
    @latest_completed_move = nil
    @result = nil
  end

  # Returns this game's Board, for use inside the Model. Never returned to the View.
  # Called by: MatchController, Rules.
  def board
    @board
  end

  # Returns :preparing, :active or :ended.
  # Called by: MatchController, Rules.
  def phase
    @phase
  end

  # Returns the side whose turn it is.
  # Called by: MatchController, Rules.
  def current_side
    @current_side
  end

  # During setup, returns the starter until its Arrangement is approved, then the other
  # side. Returns nil once both are approved.
  # Called by: MatchController, Rules (UC-M6, UC-V1).
  def next_arranger
    case @arrangements_approved
    when 0 then @starter
    when 1 then other_side(@starter)
    end
  end

  # Returns whether that side has completed its first Move (Rule 18).
  # Called by: Rules (UC-M7, UC-M8).
  def first_move_done?(side)
    @first_move_done[side]
  end

  # Counts one approved Arrangement. After the second, sets the phase to :active with the
  # starter to move.
  # Called by: MatchController (UC-M1, UC-V2).
  def approve_arrangement
    @arrangements_approved += 1
    return unless @arrangements_approved == 2

    @phase = :active
    @current_side = @starter
  end

  # Returns the Move in progress, including one waiting for a direction choice, or nil.
  # Called by: MatchController (UC-M3, UC-V3).
  def active_move
    @active_move
  end

  # Returns the last completed Move, or nil before any Move has finished.
  # Called by: MatchController (UC-V5).
  def latest_completed_move
    @latest_completed_move
  end

  # Returns the game result, or nil while the game continues.
  # Called by: MatchController (UC-V5, UC-V6).
  def result
    @result
  end

  # Creates a new Move for the current side starting at origin, keeps it as the active
  # Move and returns it.
  # Called by: MatchController (UC-M3).
  def begin_move(origin)
    @active_move = Move.new(@current_side, origin)
  end

  # Ends the active Move. Marks the current side's first Move as done and keeps the Move
  # as the latest completed Move. If result is nil, the turn passes to the other side.
  # Otherwise stores the result and sets the phase to :ended.
  # Called by: MatchController (UC-M3).
  def complete_move(result)
    @first_move_done[@current_side] = true
    @latest_completed_move = @active_move
    @active_move = nil
    if result.nil?
      @current_side = other_side(@current_side)
    else
      @result = result
      @phase = :ended
    end
  end
  
  private

  def other_side(side)
    side == :north ? :south : :north
  end
end
