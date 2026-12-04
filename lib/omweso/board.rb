require_relative 'territory'

# Board — Board subsystem
# Responsibility: Holds the two Territories and finds the Territory or Pit for a
# coordinate. It moves Seeds only when MatchController tells it to, and never checks rules.
class Board
  # territories: Hash<Side, Territory> — the North and South Territory objects, keyed by side

  # Creates the North and South Territories.
  # Called by: MatchController (UC-M1, UC-M2).
  def initialize
    @territories = { north: Territory.new(:north), south: Territory.new(:south) }
  end

  # Passes the approved counts to that side's Territory. The other Territory does not change.
  # Called by: MatchController (UC-M2, UC-V2).
  def apply_arrangement(side, counts)
    territory_of(side).apply_arrangement(counts)
  end

  # Returns the 32 Seed counts as a new array of four rows (a to d) of eight, built from
  # each Territory's display_counts().
  # Called by: MatchController (UC-M4, UC-V4).
  def display_counts
    territory_of(:north).display_counts + territory_of(:south).display_counts
  end

  # Returns :north for a pit in row a or b, and :south for a pit in row c or d.
  # Called by: Rules, and Board itself (UC-M7).
  def owner(pit)
    %w[a b].include?(pit[0]) ? :north : :south
  end

  # Returns the number of Seeds in that pit.
  # Called by: Rules (UC-M7, UC-M8).
  def seed_count(pit)
    find_pit(pit).seed_count
  end

  # Empties that pit and returns how many Seeds it held.
  # Called by: MatchController (UC-M3, UC-M5).
  def lift(pit)
    find_pit(pit).lift_all
  end

  # Has the Territory that owns origin sow held Seeds from origin in the given direction,
  # and returns the landing pit. The Seeds have already been lifted.
  # Called by: MatchController (UC-M4).
  def sow(origin, held, direction)
    territory_of(owner(origin)).sow(origin, held, direction)
  end

  # Asks the owning Territory where the last Seed would land and whether that pit already
  # held Seeds, without moving any Seeds. Returns { pit: String, occupied: Boolean }.
  # Called by: Rules (UC-M7).
  def predict_landing(origin, held, direction)
    territory_of(owner(origin)).predict_landing(origin, held, direction)
  end

  # Returns the opponent's two pits in the same Column, inner pit first.
  # For b3 it returns ["c3", "d3"].
  # Called by: MatchController, Rules (UC-M5, UC-M7, UC-M8).
  def opposing_pits(pit)
    column = pit[1..]
    rows = owner(pit) == :north ? %w[c d] : %w[b a]
    rows.map { |row| "#{row}#{column}" }
  end

  # Returns whether any of that side's pits holds two or more Seeds, by asking its Territory.
  # Called by: Rules (UC-M9).
  def has_playable_pit?(side)
    territory_of(side).has_playable_pit?
  end

  private

  # Returns the Territory for a side.
  # Called by: Board itself.
  def territory_of(side)
    @territories[side]
  end

  # Returns the Pit at a coordinate, from the owning Territory's pit_at().
  # Called by: Board itself, from seed_count and lift.
  def find_pit(label)
    territory_of(owner(label)).pit_at(label)
  end
end
