require "test_helper"

# Checks that simultaneous requests cannot corrupt a Game.
class ConcurrencyTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false

  test "a duplicate move is saved only once" do
    id, player, pit = start_game
    twins = 2.times.map { open_session.tap { |s| sign_in(s, player) } }
    twins.map { |s| Thread.new { s.post "/games/#{id}/move", params: { pit: pit } } }.each(&:join)
    assert_equal 1, MoveRecord.where(game_record_id: id).count
  end

  test "only one of several simultaneous joins gets the seat" do
    host = open_session
    sign_in(host, players(:one))
    host.post "/games"
    id = GameRecord.order(:id).last.id
    racers = 4.times.map do
      player = Player.create!(username: "racer-#{SecureRandom.hex(4)}", password: "test-password")
      open_session.tap { |s| sign_in(s, player, "test-password") }
    end
    racers.map { |s| Thread.new { s.post "/games/#{id}/join" } }.each(&:join)
    game = GameRecord.find(id)
    assert game.started?, "nobody got the seat"
    assert_not_nil game.south_player_id
    assert racers.all? { |s| s.response.redirect? }, "a join returned an error page"
  end

  test "the lock lets simultaneous writers finish without errors" do
    host = open_session
    sign_in(host, players(:one))
    host.post "/games"
    id = GameRecord.order(:id).last.id
    errors = []
    threads = 4.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          GameRecord.find(id).exclusive_lock do
            sleep 0.05
            MoveRecord.create!(game_record_id: id, pit: "zz")
          end
        end
      rescue => e
        errors << e.class.name
      end
    end
    threads.each(&:join)
    saved = MoveRecord.where(game_record_id: id).count
    puts "saved: #{saved}, errors: #{errors.tally}"
    assert_empty errors
    assert_equal 4, saved
  end

  private

  def sign_in(session, player, password = "password")
    session.post "/sign_in", params: { username: player.username, password: password }
  end

  def start_game
    north = open_session
    south = open_session
    sign_in(north, players(:one))
    sign_in(south, players(:two))
    north.post "/games"
    id = GameRecord.order(:id).last.id
    south.post "/games/#{id}/join"
    starter = GameRecord.find(id).starter
    mover, other = starter == "north" ? [ north, south ] : [ south, north ]
    player = starter == "north" ? players(:one) : players(:two)
    pit = starter == "north" ? "a1" : "c1"
    [ mover, other ].each do |s|
      s.post "/games/#{id}/arrange",
             params: { first_row: "4 4 4 4 4 4 4 4", second_row: "0 0 0 0 0 0 0 0" }
    end
    [ id, player, pit ]
  end
end