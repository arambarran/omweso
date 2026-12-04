# Pit — Board subsystem
# Responsibility: Stores the number of Seeds in one pit. Seeds are interchangeable,
# so there is no Seed class; a Pit only keeps a count.
class Pit
  # seed_count: Integer — the non-negative number of seeds stored in this pit.

  # Stores the starting number of Seeds.
  # Called by: Territory (UC-M2).
  def initialize(count)
    @seed_count = count
  end

  # Returns the number of Seeds.
  # Called by: Territory, Board (UC-M4, UC-M9, UC-V4).
  def seed_count
    @seed_count
  end

  # Sets the number of Seeds, when an approved Arrangement is applied.
  # Called by: Territory (UC-M2).
  def replace_count(count)
    @seed_count = count
  end

  # Adds one Seed.
  # Called by: Territory (UC-M4).
  def add_seed
    @seed_count += 1
  end

  # Empties the pit and returns how many Seeds it held.
  # Called by: Board (UC-M3, UC-M5).
  def lift_all
    lifted = @seed_count
    @seed_count = 0
    lifted
  end
end