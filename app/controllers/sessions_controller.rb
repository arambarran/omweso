class SessionsController < ApplicationController
  def new
    return redirect_to root_path if current_player

    @player = Player.new
  end

  def create
    player = Player.find_by(username: params[:username].to_s.strip)
    if player && player.password == params[:password]
      session[:player_id] = player.id
      redirect_to root_path, notice: "Signed in as #{player.username}."
    else
      @player = Player.new
      flash.now[:alert] = "Invalid username or password."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    session.delete(:player_id)
    redirect_to sign_in_path, notice: "Signed out."
  end
end