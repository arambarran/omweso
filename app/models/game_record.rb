# Stores the actions needed to rebuild a game through MatchController.
# The game logic already defines Game, so persistence uses GameRecord.
class GameRecord < ApplicationRecord
  def started?
    !starter.nil?
  end

  def match_controller
    @match_controller ||= replay
  end

  private

  def replay
    return MatchController.new unless started?

    match = start_like_before
    2.times do
      side = match.next_arranger
      seeds = side == :north ? north_seeds : south_seeds
      match.submit_arrangement(side, seeds.split.map(&:to_i)) if seeds
    end
    match
  end

  # The unchanged facade chooses randomly; retry until the saved starter is chosen.
  def start_like_before
    loop do
      match = MatchController.new
      return match if match.start_game[:starter].to_s == starter
    end
  end
end
