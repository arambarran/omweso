require "test_helper"

class GameRecordTest < ActiveSupport::TestCase
  test "replays both saved starters through setup and the first turn" do
    seeds = Array.new(16, 2).join(" ")

    %w[north south].each do |starter|
      game = GameRecord.create!(starter: starter)
      assert_equal starter.to_sym, game.match_controller.next_arranger

      game.update!(north_seeds: seeds, south_seeds: seeds)
      state = GameRecord.find(game.id).match_controller.board_state
      assert_equal :active, state[:phase]
      assert_equal starter.to_sym, state[:current_side]
    end
  end

  test "records a check-in at most once every 30 seconds" do
    game = GameRecord.create!(north_player: players(:one))
    start = Time.current

    game.seen!(:north, start)
    game.seen!(:north, start + 10.seconds)
    assert_in_delta start, game.reload.north_last_seen_at, 1

    game.seen!(:north, start + 31.seconds)
    assert_in_delta start + 31.seconds, game.reload.north_last_seen_at, 1
  end

  test "a seated player is away after 5 minutes unseen, an empty seat never is" do
    game = GameRecord.create!(north_player: players(:one), north_last_seen_at: Time.current)

    assert_not game.away?(:north)
    assert game.away?(:north, 6.minutes.from_now)
    assert_not game.away?(:south, 6.minutes.from_now)
  end

  test "a waiting game is open to join only while North was seen in the last 30 minutes" do
    fresh = GameRecord.create!(north_player: players(:one), north_last_seen_at: 10.minutes.ago)
    stale = GameRecord.create!(north_player: players(:one), north_last_seen_at: 31.minutes.ago)
    started = GameRecord.create!(north_player: players(:one), north_last_seen_at: Time.current, starter: "north")

    open_ids = GameRecord.open_to_join.ids
    assert_includes open_ids, fresh.id
    assert_not_includes open_ids, stale.id
    assert_not_includes open_ids, started.id
    assert fresh.open_to_join?
    assert_not stale.open_to_join?
  end

  test "only allows a valid side or no starter" do
    assert GameRecord.new.valid?
    assert_not GameRecord.new(starter: "east").valid?
  end
end
