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
    return @match_controller if @match_controller

    @match_controller, @last_reply = replay(saved_moves)
    @match_controller
  end

  def waiting_pit
    match_controller
    @last_reply[:origin] if @last_reply && @last_reply[:kind] == :direction_choice_required
  end

  # Other viewers see the last completed turn while the mover chooses a direction.
  def visible_match(side)
    match = match_controller
    return match unless waiting_pit && side != match.board_state[:current_side]

    replay(saved_moves[0...-1]).first
  end

  private

  def saved_moves
    @saved_moves ||= move_records.order(:id).to_a
  end

  def replay(moves)
    return [ MatchController.new, nil ] unless started?

    match = MatchController.new
    match.start_game(starter: starter.to_sym)
    2.times do
      side = match.next_arranger
      seeds = side == :north ? north_seeds : south_seeds
      match.submit_arrangement(side, seeds.split.map(&:to_i)) if seeds
    end
    reply = nil
    moves.each do |move|
      reply = match.make_move(move.pit)
      move.directions.to_s.split.each { |direction| reply = match.submit_direction(direction.to_sym) }
    end
    [ match, reply ]
  end
end
