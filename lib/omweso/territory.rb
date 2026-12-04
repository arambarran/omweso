require_relative 'pit'

# Territory — Board subsystem
# Responsibility: Owns one side's 16 Pits and the order in which they are sown (its ring).
#
# North normal ring: a8 a7 a6 a5 a4 a3 a2 a1 b1 b2 b3 b4 b5 b6 b7 b8
# South normal ring: d1 d2 d3 d4 d5 d6 d7 d8 c8 c7 c6 c5 c4 c3 c2 c1
# Normal sowing follows the ring forwards; reverse sowing follows it backwards.
# Rows b and c are the inner rows.
class Territory
  # side: Side              — the side owning this territory (:north / :south)
  # pits: Hash<String, Pit> — the 16 owned Pit objects, keyed by displayed coordinate
  # ring: String[]          — the fixed sequence of 16 coordinates for normal sowing

  # Display rows (outer row first for North, inner row first for South), as in display_counts().
  ROWS = { north: %w[a b], south: %w[c d] }.freeze
  OUTER_ROW = { north: 'a', south: 'd' }.freeze
  RING = {
    north: %w[a8 a7 a6 a5 a4 a3 a2 a1 b1 b2 b3 b4 b5 b6 b7 b8],
    south: %w[d1 d2 d3 d4 d5 d6 d7 d8 c8 c7 c6 c5 c4 c3 c2 c1]
  }.freeze

  # Creates the side's 16 Pits, with four Seeds in each outer-row pit (row a for North,
  # row d for South) and none in the inner row, and sets up the normal sowing ring.
  # Called by: Board (UC-M2).
  def initialize(side)
    @side = side
    @pits = {}
    display_labels.each do |label|
      @pits[label] = Pit.new(label.start_with?(OUTER_ROW[side]) ? 4 : 0)
    end
    @ring = RING[side].dup
  end

  # Returns the side that owns this Territory.
  # Called by: not used by another class in this design.
  def side
    @side
  end

  # Returns the Pit at a coordinate in this Territory. Used only inside the Model.
  # Called by: Board (UC-M5).
  def pit_at(label)
    @pits[label]
  end

  # Returns the Seed counts of this side's two rows, columns 1 to 8, as two new arrays:
  # a then b for North, c then d for South.
  # Called by: Board (UC-M4, UC-V4).
  def display_counts
    ROWS[@side].map do |row|
      (1..8).map { |column| @pits["#{row}#{column}"].seed_count }
    end
  end

  # Sets each of the 16 pits to its count, taking the counts in the same row order as
  # display_counts(). Rules has already checked them.
  # Called by: Board (UC-M2).
  def apply_arrangement(counts)
    display_labels.each_with_index do |label, i|
      @pits[label].replace_count(counts[i])
    end
  end

  # Drops one Seed into each of the next held pits after origin, following the ring
  # forwards for :normal and backwards for :reverse, going round again if needed.
  # Returns the pit (String) that received the last Seed.
  # Called by: Board (UC-M4).
  def sow(origin, held, direction)
    index = @ring.index(origin)
    held.times do
      index = (index + step(direction)) % @ring.size
      @pits[@ring[index]].add_seed
    end
    @ring[index]
  end

  # Works out where sow() would drop its last Seed and whether that pit already held
  # Seeds, without changing anything. Returns { pit: String, occupied: Boolean }.
  # Called by: Board, from predict_landing (UC-M7).
  def predict_landing(origin, held, direction)
    landing = @ring[(@ring.index(origin) + step(direction) * held) % @ring.size]
    # With 17+ Seeds the lap passes the landing pit more than once; every earlier pass
    # drops a Seed there before the last one arrives.
    earlier_drops = (held - 1) / @ring.size
    { pit: landing, occupied: @pits[landing].seed_count + earlier_drops > 0 }
  end

  # Returns whether any of the 16 pits holds two or more Seeds.
  # Called by: Board (UC-M9).
  def has_playable_pit?
    @pits.values.any? { |pit| pit.seed_count >= 2 }
  end

  private

  # The 16 coordinates in display order: first row columns 1-8, then second row 1-8.
  def display_labels
    ROWS[@side].flat_map { |row| (1..8).map { |column| "#{row}#{column}" } }
  end

  # +1 to follow the ring forwards (:normal), -1 to follow it backwards (:reverse).
  def step(direction)
    direction == :reverse ? -1 : 1
  end
end