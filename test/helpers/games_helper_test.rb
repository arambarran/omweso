require "test_helper"

class GamesHelperTest < ActionView::TestCase
  SEEDS = Array.new(16, 2).join(" ")

  def south_game(*pits)
    game = GameRecord.create!(starter: "south", north_seeds: SEEDS, south_seeds: SEEDS)
    pits.each { |pit| game.move_records.create!(pit: pit) }
    GameRecord.find(game.id)
  end

  test "asks for a pit when a move can be made" do
    game = south_game("c1")

    assert_includes board_text(game.match_controller, game.waiting_pit), "North's turn. Choose a pit:"
  end

  test "asks for a direction, not a pit, while a move waits for one" do
    game = south_game("c1", "a1", "c2")
    assert_equal "c2", game.waiting_pit

    text = board_text(game.match_controller, game.waiting_pit)
    assert_includes text, "South's turn. Choose a direction:"
    assert_not_includes text, "Choose a pit"
  end
end
