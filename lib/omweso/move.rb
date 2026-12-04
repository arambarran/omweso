require 'set'

# Move — Board subsystem
# Responsibility: Keeps what is needed to finish one Move (the lap waiting to be sown and
# the sowing states already seen) and a record of its laps for display.
#
# Pending lap (Hash): { origin: String, held: Integer, kind: LapKind, directions: Direction[] }
# Lap record (Hash):  { origin: String, landing: String, held: Integer, direction: Direction,
#                       kind: LapKind, explicit_choice: Boolean, capture: Hash or nil }
# Capture record:     { column: Integer (1-8), held: Integer, origin: String }
# Move summary (info): { side: Side, origin: String, laps: Hash[] }
class Move
  # side: Side               — the side carrying out this move
  # origin: String           — the move's original coordinate
  # pending_lap: Hash?       — the prepared lap and held seeds, or nil
  # seen_states: Set<Array>  — previously recorded lap-start keys for this move
  # laps: Hash[]             — the ordered completed laps, with capture details when present

  # Stores the side and the starting pit, with no lap waiting, no sowing states seen and
  # no laps recorded.
  # Called by: Game (UC-M3).
  def initialize(side, origin)
    @side = side
    @origin = origin
    @pending_lap = nil
    @seen_states = Set.new
    @laps = []
  end

  # Returns the lap waiting to be sown (origin, held, kind and allowed directions), or nil.
  # Called by: MatchController (UC-M3, UC-V3).
  # Returns Hash?
  def pending_lap
    @pending_lap
    # if @pending_lap != nil
    #     @pending_lap
    # else
    #     nil
    # end
  end

  # Stores the next lap to be sown.
  # Called by: MatchController (UC-M3, UC-M5).
  # Returns void
  def plan_lap(lap)
    @pending_lap = lap
  end

  # Removes the waiting lap and returns it, once its direction is settled.
  # A rejected direction choice does not call it.
  # Called by: MatchController (UC-M3).
  # Returns Hash
  def take_pending_lap
    pending_lap_copy = @pending_lap.dup
    #@laps.append(pending_lap_copy)
    @pending_lap = nil
    pending_lap_copy
  end

  # Records the sowing state at the start of a lap: [counts, held, origin, direction].
  # Returns true if the same state was already recorded in this Move (Rule 20), otherwise false.
  # Called by: MatchController (UC-M4).
  # Returns Bool
  def remember_state(key)
    if @seen_states.include?(key)
      true
    else
      @seen_states.add(key)
      false
    end
  end

  # Adds a sown lap to the Move's record.
  # Called by: MatchController (UC-M4).
  # Returns void
  def record_lap(lap)
    @laps.append(lap)
  end

  # Attaches a Capture (the Column, the Seeds captured and the pit they are re-sown from)
  # to the last recorded lap.
  # Called by: MatchController (UC-M5).
  # Returns void
  def record_capture(capture)
    last_lap = @laps.last
    last_lap[:capture] = capture
  end

  # Returns a new copy of the Move for display: the side, the starting pit and every lap
  # with any Capture. Changing the copy cannot change the Move.
  # Called by: MatchController (UC-V5).
  def info
    current_side = @side.clone
    current_origin = @origin.clone
    current_laps = Marshal.load(Marshal.dump(@laps))#@laps.deep_dup
    move = {side: current_side, origin: current_origin, laps: current_laps}
    move
  end
end
