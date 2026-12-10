# Stores the actions needed to rebuild a game through MatchController.
# The game logic already defines Game, so persistence uses GameRecord.
class GameRecord < ApplicationRecord
  has_many :move_records, dependent: :destroy

  WRITE_LOCK = Mutex.new

  def exclusive_lock(&block)
    WRITE_LOCK.synchronize { with_lock(&block)}
  end

  broadcasts_refreshes_to ->(game) { "game_#{game.id}" }

  def started?
    !starter.nil?
  end

  def match_controller
    @match_controller ||= replay
  end

  def state_version
    Digest::MD5.hexdigest([starter, north_seeds, south_seeds, move_records.order(:id).pluck(:id, :directions)].to_json)
  end

  def waiting_pit
    match_controller
    @last_reply[:origin] if @last_reply && @last_reply[:kind] == :direction_choice_required
  end

  private

  def replay
    @last_reply = nil
    return MatchController.new unless started?

    match = start_like_before
    2.times do
      side = match.next_arranger
      seeds = side == :north ? north_seeds : south_seeds
      match.submit_arrangement(side, seeds.split.map(&:to_i)) if seeds
    end
    move_records.order(:id).each do |move|
      @last_reply = match.make_move(move.pit)
      move.directions.to_s.split.each { |direction| @last_reply = match.submit_direction(direction.to_sym) }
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
