# Handles player requests and persistence; MatchController owns the game rules.
class GamesController < ApplicationController
  before_action :require_player
  before_action :load_game, except: [ :index, :create ]

  STALE_MESSAGE = "the game changed since your page loaded; check the board and try again"

  def index
    @my_games = current_player.fetchGames.order(id: :desc).map do |game|
      { id: game.id, side: game.side_for(current_player).to_s }
    end
    @open_games = GameRecord.open_to_join
      .where.not(north_player_id: current_player.id)
      .order(id: :desc)
      .pluck(:id)
  end

  def create
    game = GameRecord.create!(north_player: current_player, north_last_seen_at: Time.current)
    redirect_to game_path(game)
  end

  def show
    record_seen
    @match = @game.match_controller
    @step = next_step
    @board_match = @game.visible_match(@side)
    # The other seated Players who have not been seen lately.
    @away_sides = %i[north south].reject { |side| side == @side }.select { |side| @game.away?(side) }
    # A page waiting on someone else reloads itself, in case a refresh message was missed.
    @refresh = %i[join wait_for_opponent wait watch].include?(@step)
    @game_id = @game.id
    @started = @game.started?
    @starter = @game.starter
    @arranging = @started && !@match.next_arranger.nil?
    @waiting_pit = @game.waiting_pit if @step == :choose_direction
    @opening_turn = @match.board_state&.dig(:phase) == :active && !@game.move_records.exists?
    @version = @game.state_version
  end

  # Called by a seated Player's open Game page every SEEN_EVERY.
  def seen
    return head(:forbidden) unless @side

    record_seen
    head :no_content
  end

  def join
    reason = @game.exclusive_lock do
      next if @game.started? || @game.side_for(current_player)
      # Checked under the lock, so a Game cannot expire and be joined at once.
      next "that game is no longer open" unless @game.open_to_join?

      reply = @game.match_controller.start_game
      @game.update!(south_player: current_player, starter: reply[:starter].to_s,
                    south_last_seen_at: Time.current)
      nil
    end
    flash[:alert] = "Join rejected: #{reason}." if reason
    redirect_to game_path(@game)
  rescue ActiveRecord::StatementInvalid => error
    # SQLite can reject a concurrent write. Only a committed join receives a seat.
    raise unless error.cause.is_a?(SQLite3::BusyException)

    redirect_to game_path(@game), alert: "The game is busy. Please try joining again."
  end

  def arrange
    rows = [ params[:first_row], params[:second_row] ].map { |row| row.to_s.split }
    return back_to_board("Arrangement", reject("each row needs 8 whole numbers")) unless rows_ok?(rows)
    return back_to_board("Arrangement", reject("you are not playing in this game")) if @side.nil?

    seeds = rows.flatten.join(" ")
    reply = @game.exclusive_lock do
      next reject(STALE_MESSAGE) unless fresh?
      # Rebuild after locking so an approved arrangement cannot be overwritten.
      result = @game.match_controller.submit_arrangement(@side, seeds.split.map(&:to_i))
      if accepted?(result)
        @game.update!(@side == :north ? { north_seeds: seeds } : { south_seeds: seeds })
      end
      result
    end
    flash[:notice] = "Your seed arrangement was accepted." if accepted?(reply)
    back_to_board("Arrangement", reply)
  rescue ActiveRecord::StatementInvalid => error
    raise unless error.cause.is_a?(SQLite3::BusyException)

    back_to_board("Arrangement", reject("the game is busy; please try again"))
  end

  def move
    reply = @game.exclusive_lock do
      @match = @game.match_controller
      next reject(STALE_MESSAGE) unless fresh?
      next reject("it is not your turn") unless my_turn?

      pit = params[:pit].to_s.strip.downcase
      result = @match.make_move(pit)
      @game.move_records.create!(pit: pit) if accepted?(result)
      result
    end
    back_to_board("Move", reply)
  rescue ActiveRecord::StatementInvalid => error
    raise unless error.cause.is_a?(SQLite3::BusyException)

    back_to_board("Move", reject("the game is busy; please try again"))
  end

  def direction
    reply = @game.exclusive_lock do
      @match = @game.match_controller
      next reject(STALE_MESSAGE) unless fresh?
      next reject("it is not your turn") unless my_turn?

      choice = %w[normal reverse].include?(params[:direction]) ? params[:direction] : nil
      result = @match.submit_direction(choice&.to_sym)
      if accepted?(result)
        move = @game.move_records.last
        move.update!(directions: "#{move.directions} #{choice}".strip)
      end
      result
    end
    back_to_board("Direction", reply)
  rescue ActiveRecord::StatementInvalid => error
    raise unless error.cause.is_a?(SQLite3::BusyException)

    back_to_board("Direction", reject("the game is busy; please try again"))
  end

  private

  def load_game
    @game = GameRecord.find(params[:id])
    @side = @game.side_for(current_player)
  end

  def record_seen
    @game.seen!(@side) if @side
  rescue ActiveRecord::StatementInvalid => error
    # A busy database only skips this check-in; the next one tries again.
    raise unless error.cause.is_a?(SQLite3::BusyException)
  end

  def next_step
    return (@side ? :wait_for_opponent : :join) unless @game.started?
    return :watch if @side.nil?

    state = @match.board_state
    case state[:phase]
    when :preparing
      @match.next_arranger == @side ? :arrange : :wait
    when :active
      return :wait if state[:current_side] != @side

      @game.waiting_pit ? :choose_direction : :move
    else
      :over
    end
  end

  def my_turn?
    @side && @side == @match.board_state&.dig(:current_side)
  end

  #The browsers send version of their page shown, a mismatch means the page is stale
  def fresh?
    params[:version].blank? || params[:version] == @game.state_version
  end

  def rows_ok?(rows)
    rows.all? { |row| row.size == 8 && row.all? { |n| n.match?(/\A\d+\z/) } }
  end

  def accepted?(reply)
    reply[:kind] != :rejected
  end

  def reject(reason)
    { kind: :rejected, reason: reason }
  end

  def back_to_board(what, reply)
    flash[:alert] = "#{what} rejected: #{reply[:reason]}." unless accepted?(reply)
    redirect_to game_path(@game)
  end
end
