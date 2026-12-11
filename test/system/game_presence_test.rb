require "application_system_test_case"

# Checks the browser side of reconnection in real (headless) Chrome:
# the 20-second refresh of a waiting page and the 30-second check-in.
# Slow on purpose (about a minute): it waits for the real timers.
# Run with: bin/rails test:system
class GamePresenceTest < ApplicationSystemTestCase
  def sign_in(player)
    visit sign_in_path
    fill_in "username", with: player.username
    fill_in "password", with: "password"
    click_on "Sign in"
    assert_button "Sign out"
  end

  # Waits up to `seconds` for the block to return true.
  def eventually(seconds)
    deadline = Time.current + seconds
    until yield
      flunk "condition not met within #{seconds} seconds" if Time.current > deadline
      sleep 1
    end
  end

  test "waiting pages refresh themselves, open pages check in, and an away opponent is shown" do
    north = players(:one)
    south = players(:two)

    using_session(:north) do
      sign_in north
      click_on "New game"
      assert_text "Waiting for an opponent to join."
    end
    game = GameRecord.last

    using_session(:south) do
      sign_in south
      visit game_path(game)
      click_on "Join as South"
      assert_text "You are South."
    end

    # Tests send no Action Cable messages, so only the 20-second refresh
    # can bring North's page up to date with South's join.
    using_session(:north) do
      assert_no_text "Waiting for an opponent to join.", wait: 25
    end

    arranger = game.reload.match_controller.next_arranger
    waiter = arranger == :north ? :south : :north
    column = "#{arranger}_last_seen_at"

    # The arranging page does not refresh, so only its check-in can update its time.
    game.update_columns(column => 10.minutes.ago)
    eventually(40) { game.reload[column] > 1.minute.ago }

    # The arranger leaves the Game page, so their check-ins stop.
    using_session(arranger) { visit root_path }
    sleep 1 # let any check-in already on its way arrive first
    game.update_columns(column => 10.minutes.ago)

    # The waiting page refreshes itself and shows the arranger as away.
    using_session(waiter) do
      assert_text "#{arranger.to_s.capitalize} is away (last seen 10 minutes ago).", wait: 25
    end
  end
end
