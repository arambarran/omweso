module GamesHelper
  # Render the M3 presentation into a string for the board view.
  def board_text(match)
    screen = StringIO.new
    presentation = Presentation.new(match, screen)
    presentation.present_move_result
    presentation.present_board_state if screen.string.empty?
    screen.string
  end
end
