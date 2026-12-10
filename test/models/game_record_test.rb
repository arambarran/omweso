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

  test "only allows a valid side or no starter" do
    assert GameRecord.new.valid?
    assert_not GameRecord.new(starter: "east").valid?
  end
end
