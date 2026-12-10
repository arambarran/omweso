# Stores the actions needed to rebuild a game through MatchController.
# The game logic already defines Game, so persistence uses GameRecord.
class GameRecord < ApplicationRecord
  has_many :move_records, dependent: :destroy
  belongs_to :north_player, class_name: "Player", optional: true
  belongs_to :south_player, class_name: "Player", optional: true
  validates :starter, inclusion: { in: %w[north south] }, allow_nil: true

  broadcasts_refreshes_to ->(game) { "game_#{game.id}" }

  def started?
    !starter.nil?
  end

  def side_for(player)
    return nil unless player
    return :north if north_player_id == player.id
    return :south if south_player_id == player.id

    nil
  end

  def match_controller
    @match_controller ||= replay
  end

  def waiting_pit
    match_controller
    @last_reply[:origin] if @last_reply && @last_reply[:kind] == :direction_choice_required
  end

  private

  def replay
    @last_reply = nil
    return MatchController.new unless started?

    match = MatchController.new
    match.start_game(starter: starter.to_sym)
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
end
