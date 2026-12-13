require "test_helper"

# Checks that a request made from an out-of-date page is rejected.
class StaleRequestTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false

  setup do
    north = open_session
    south = open_session
    sign_in(north, players(:one))
    sign_in(south, players(:two))
    north.post "/games"
    @id = GameRecord.order(:id).last.id
    south.post "/games/#{@id}/join"
    assert GameRecord.find(@id).started?, "setup: the game did not start"
    starter = GameRecord.find(@id).starter
    @mover, other = starter == "north" ? [ north, south ] : [ south, north ]
    @pit = starter == "north" ? "a1" : "c1"
    [ @mover, other ].each do |s|
      s.post "/games/#{@id}/arrange",
             params: { first_row: "4 4 4 4 4 4 4 4", second_row: "0 0 0 0 0 0 0 0" }
    end
  end

  test "a move with an out-of-date version is rejected" do
    @mover.post "/games/#{@id}/move", params: { pit: @pit, version: "stale" }
    assert_equal 0, MoveRecord.where(game_record_id: @id).count
  end

  test "a move with the current version is accepted" do
    version = GameRecord.find(@id).state_version
    @mover.post "/games/#{@id}/move", params: { pit: @pit, version: version }
    assert_equal 1, MoveRecord.where(game_record_id: @id).count
  end

  test "the version changes after an accepted move" do
    before = GameRecord.find(@id).state_version
    @mover.post "/games/#{@id}/move", params: { pit: @pit }
    assert_not_equal before, GameRecord.find(@id).state_version
  end

  private

  def sign_in(session, player)
    session.post "/sign_in", params: { username: player.username, password: "password" }
  end
end