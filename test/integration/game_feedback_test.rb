require "test_helper"

class GameFeedbackTest < ActionDispatch::IntegrationTest
  test "setup feedback and board visibility across a direction choice" do
    north, south, spectator = 3.times.map { open_session }
    north.post sign_in_path, params: { username: players(:one).username, password: "password" }
    north.assert_redirected_to root_path
    south.post sign_in_path, params: { username: players(:two).username, password: "password" }
    south.assert_redirected_to root_path
    spectator.post players_path, params: { player: { username: "spectator", password: "test-password" } }
    spectator.assert_redirected_to root_path
    north.post games_path
    game = GameRecord.last
    south.post join_game_path(game)
    spectator.post join_game_path(game)
    spectator.follow_redirect!
    assert_includes spectator.response.body, "This game is full."

    south_starts = game.reload.starter == "south"
    mover, opponent = south_starts ? [ south, north ] : [ north, south ]
    seeds = { first_row: "2 2 2 2 2 2 2 2", second_row: "2 2 2 2 2 2 2 2" }
    [ mover, opponent ].each do |player|
      player.post arrange_game_path(game), params: seeds
      player.follow_redirect!
      assert_includes player.response.body, "Your seed arrangement was accepted."
    end
    [ mover, opponent ].each do |player|
      player.get game_path(game)
      assert_includes player.response.body, "The game has started."
      assert_includes player.response.body, "North plays rows a and b. South plays rows c and d."
    end

    first, second, third = south_starts ? %w[c1 a1 c2] : %w[b8 d8 b7]
    mover.post move_game_path(game), params: { pit: first }
    opponent.post move_game_path(game), params: { pit: second }
    before = board_rows(opponent, game)
    mover.post move_game_path(game), params: { pit: third }
    assert_not_equal before, board_rows(mover, game)
    assert_includes mover.response.body, "Both directions are legal"
    [ opponent, spectator ].each do |viewer|
      assert_equal before, board_rows(viewer, game)
      assert_not_includes viewer.response.body, "Both directions are legal"
    end

    mover.post direction_game_path(game), params: { direction: "normal" }
    finished = board_rows(mover, game)
    assert_not_equal before, finished
    assert_equal finished, board_rows(opponent, game)
    assert_equal finished, board_rows(spectator, game)
  end

  private

  def board_rows(player, game)
    player.get game_path(game)
    board = Nokogiri::HTML(player.response.body).at_css("pre.board")
    rows = board.text.lines.grep(/^[a-d] \|/)
    assert_equal 4, rows.size
    rows
  end
end
