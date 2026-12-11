require "test_helper"

# Reconnection and abandoned seats: last-seen check-ins, the open-games list,
# and the "away" message. The game logic itself is not involved.
class ReconnectionTest < ActionDispatch::IntegrationTest
  def sign_in(player)
    post sign_in_path, params: { username: player.username, password: "password" }
  end

  def sign_out
    delete sign_out_path
  end

  # North (player one) creates a Game; South (player two) joins it.
  def started_game
    sign_in players(:one)
    post games_path
    game = GameRecord.last
    sign_out
    sign_in players(:two)
    post join_game_path(game)
    sign_out
    game.reload
  end

  test "creating and joining record each Player as seen" do
    game = started_game

    assert game.north_last_seen_at.present?
    assert game.south_last_seen_at.present?
  end

  test "a waiting game leaves the open list after 30 minutes and can no longer be joined" do
    sign_in players(:one)
    post games_path
    game = GameRecord.last
    sign_out

    sign_in players(:two)
    get root_path
    assert_select "li", text: /Game #{game.id}/

    travel 31.minutes do
      get root_path
      assert_select "li", text: /Game #{game.id}/, count: 0

      post join_game_path(game)
      assert_nil game.reload.south_player_id
      assert_equal "Join rejected: that game is no longer open.", flash[:alert]
    end
  end

  test "a waiting game is listed again when North comes back" do
    sign_in players(:one)
    post games_path
    game = GameRecord.last

    travel 31.minutes do
      get game_path(game)
      sign_out
      sign_in players(:two)
      get root_path
      assert_select "li", text: /Game #{game.id}/
    end
  end

  test "the open page's check-in updates the seat's last-seen time" do
    game = started_game
    sign_in players(:two)

    travel 2.minutes do
      post seen_game_path(game)
      assert_response :no_content
      assert_in_delta Time.current, game.reload.south_last_seen_at, 1
    end
  end

  test "only a seated Player can check in" do
    game = started_game
    watcher = Player.create!(username: "watcher", password: "password")
    sign_in watcher

    post seen_game_path(game)
    assert_response :forbidden
  end

  test "an opponent not seen for 5 minutes is shown as away, until they come back" do
    game = started_game

    travel 6.minutes do
      sign_in players(:one)
      get game_path(game)
      assert_select "p.away", text: /South is away \(last seen 6 minutes ago\)/
      sign_out

      # South reconnects, from any browser, and gets their seat back.
      sign_in players(:two)
      get game_path(game)
      assert_select "p", text: "You are South."
      sign_out

      sign_in players(:one)
      get game_path(game)
      assert_select "p.away", count: 0
    end
  end

  test "a page waiting on the other Player refreshes itself; a Player arranging does not" do
    game = started_game
    arranger = game.match_controller.next_arranger
    waiting = arranger == :north ? players(:two) : players(:one)
    acting = arranger == :north ? players(:one) : players(:two)

    sign_in waiting
    get game_path(game)
    assert_select "[data-game-presence-refresh-value='true']"
    sign_out

    sign_in acting
    get game_path(game)
    assert_select "[data-game-presence-refresh-value='false']"
  end
end
