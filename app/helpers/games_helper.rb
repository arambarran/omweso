module GamesHelper
  # Render the M3 presentation into a string for the board view.
  # While a Move waits for a direction, the terminal prompt line is replaced
  # so the page does not ask for a pit beside the Normal/Reverse buttons.
  def board_text(match, waiting_pit = nil, prompt: true)
    screen = StringIO.new
    presentation = Presentation.new(match, screen)
    presentation.present_move_result
    presentation.present_board_state if screen.string.empty?
    text = screen.string
    return text.sub(/ Choose a pit:$/, "") unless prompt
    return text unless waiting_pit

    text.sub(/^(\w+)'s turn\. Choose a pit:$/) { "#{$1}'s turn. Choose a direction:" }
  end

  # "North is away (last seen 7 minutes ago)."
  def away_text(game, side)
    seen = game.last_seen_at(side)
    ago = seen ? "#{time_ago_in_words(seen)} ago" : "a while ago"
    "#{side.to_s.capitalize} is away (last seen #{ago})."
  end
end
