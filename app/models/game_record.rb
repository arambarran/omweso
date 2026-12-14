# Stores the actions needed to rebuild a game through MatchController.
# The game logic already defines Game, so persistence uses GameRecord.
class GameRecord < ApplicationRecord
  has_many :move_records, dependent: :destroy

  WRITE_LOCK = Mutex.new

  def exclusive_lock(&block)
    WRITE_LOCK.synchronize { with_lock(&block)}
  end
  belongs_to :north_player, class_name: "Player", optional: true
  belongs_to :south_player, class_name: "Player", optional: true
  validates :starter, inclusion: { in: %w[north south] }, allow_nil: true

  # A seated Player's page checks in this often while it has the Game open.
  SEEN_EVERY = 30.seconds
  # A seated Player who has not been seen for this long is shown as away.
  AWAY_AFTER = 5.minutes
  # A waiting Game stays open to join while North was seen this recently.
  OPEN_FOR = 30.minutes

  # Waiting Games whose North Player still has the Game open.
  scope :open_to_join, -> { where(starter: nil).where(north_last_seen_at: OPEN_FOR.ago..) }

  broadcasts_refreshes_to ->(game) { "game_#{game.id}" }

  after_create_commit { Turbo::StreamsChannel.broadcast_refresh_to("games") }
  after_update_commit(if: :saved_change_to_starter?) { Turbo::StreamsChannel.broadcast_refresh_to("games") }

  def started?
    !starter.nil?
  end

  def open_to_join?(now = Time.current)
    !started? && north_last_seen_at.present? && north_last_seen_at >= now - OPEN_FOR
  end

  # Records that a side's Player has this Game open, at most once per SEEN_EVERY.
  # update_columns skips callbacks, so a check-in does not refresh the other page.
  def seen!(side, now = Time.current)
    column = last_seen_column(side)
    last = self[column]
    return if last && now - last < SEEN_EVERY

    update_columns(column => now)
  end

  def last_seen_at(side)
    self[last_seen_column(side)]
  end

  def seated?(side)
    side.to_sym == :north ? north_player_id.present? : south_player_id.present?
  end

  # An empty seat is never away; a seated Player is away once not seen for AWAY_AFTER.
  def away?(side, now = Time.current)
    return false unless seated?(side)

    seen = last_seen_at(side)
    seen.nil? || seen < now - AWAY_AFTER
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

  def state_version
    Digest::MD5.hexdigest([starter, north_seeds, south_seeds, move_records.order(:id).pluck(:id, :directions)].to_json)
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

  def last_seen_column(side)
    { north: "north_last_seen_at", south: "south_last_seen_at" }.fetch(side.to_sym)
  end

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
