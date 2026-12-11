class PlayersController < ApplicationController
  def create
    @player = Player.new(player_params)
    if @player.save
      session[:player_id] = @player.id
      redirect_to root_path, notice: "Welcome, #{@player.username}!"
    else
      render "sessions/new", status: :unprocessable_entity
    end
  end

  private

  def player_params
    params.require(:player).permit(:username, :password)
  end
end