# Handles player requests and persistence; MatchController owns the game rules.
class GamesController < ApplicationController
  before_action :load_game, except: [ :index, :create ]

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
    @step = next_step
    @game_id = @game.id
    @started = @game.started?
    @starter = @game.starter
    @arranging = @started && !@match.next_arranger.nil?
  end

  def join
    joined = @game.with_lock do
      next false if @game.started? || @side

      reply = @match.start_game
      @game.update!(starter: reply[:starter].to_s)
      true
    end
    take_seat(@game, :south) if joined
    redirect_to game_path(@game)
  rescue ActiveRecord::StatementInvalid => error
    # SQLite can reject a concurrent write. Only a committed join receives a seat.
    raise unless error.cause.is_a?(SQLite3::BusyException)

    redirect_to game_path(@game), alert: "The game is busy. Please try joining again."
  end

  private

  def load_game
    @game = GameRecord.find(params[:id])
    @match = @game.match_controller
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

    :watch
  end
end
