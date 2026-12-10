# Handles player requests and persistence; MatchController owns the game rules.
class GamesController < ApplicationController
  before_action :load_game, except: [ :index, :create ]

  STALE_MESSAGE = "the game changed since your page loaded; check the board and try again"

  def index
    @my_games = GameRecord.where(id: seats.keys).order(id: :desc).map do |game|
      { id: game.id, side: seats[game.id.to_s] }
    end
    @open_games = GameRecord.where(starter: nil).where.not(id: seats.keys).order(id: :desc).pluck(:id)
  end

  def create
    game = GameRecord.create!
    take_seat(game, :north)
    redirect_to game_path(game)
  end

  def show
    @match = @game.match_controller
    @step = next_step
    @game_id = @game.id
    @started = @game.started?
    @starter = @game.starter
    @arranging = @started && !@match.next_arranger.nil?
    @waiting_pit = @game.waiting_pit
    @version = @game.state_version
  end

  def join
    joined = @game.exclusive_lock do
      next false if @game.started? || @side

      reply = @game.match_controller.start_game
      @game.update!(starter: reply[:starter].to_s)
      true
    end
    take_seat(@game, :south) if joined
    flash[:alert] = "You could not join that game; it is full or already yours." unless joined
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
    @side = seats[@game.id.to_s]&.to_sym
  end

  def seats
    session[:seats] || {}
  end

  def take_seat(game, side)
    session[:seats] = seats.merge(game.id.to_s => side.to_s)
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
