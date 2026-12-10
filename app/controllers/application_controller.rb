class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern
  helper_method :current_player

  private

  # Authentication helpers to require a logged in session
  def current_player
    return @current_player if defined?(@current_player)
    @current_player = Player.find_by(id: session[:player_id])
  end

  def require_player
    return if current_player
    redirect_to sign_in_path
  end
end
