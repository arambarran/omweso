require "test_helper"

# Checks that simultaneous requests do not corrupt a game or lose writes.
class ConcurrencyTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false # threads need real commits

  setup do
    @north = open_session
    @south = open_session
    @north.post "/games"
    @id = GameRecord.order(:id).last.id
    @south.post "/games/#{@id}/join"
    starter = GameRecord.find(@id).starter
    @mover, other = starter == "north" ? [ @north, @south ] : [ @south, @north ]
    @pit = starter == "north" ? "a1" : "c1"
    [ @mover, other ].each do |s|
      s.post "/games/#{@id}/arrange",
             params: { first_row: "4 4 4 4 4 4 4 4", second_row: "0 0 0 0 0 0 0 0" }
    end
  end

  test "duplicate move is saved once" do
    2.times { @mover.post "/games/#{@id}/move", params: { pit: @pit } }
    assert_equal 1, MoveRecord.where(game_record_id: @id).count
  end

  test "only one of several simultaneous joins gets the seat" do
    @north.post "/games"
    open_id = GameRecord.order(:id).last.id
    joiners = 4.times.map { open_session }
    joiners.map { |s| Thread.new { s.post "/games/#{open_id}/join" } }.each(&:join)
    seated = joiners.count do |s|
      s.get "/games/#{open_id}"
      s.response.body.include?("You are South")
    end
    assert_equal 1, seated
  end

  test "locked writes serialize without busy errors" do
    errors = Queue.new
    4.times.map do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          GameRecord.find(@id).exclusive_lock do
            sleep 0.05
            MoveRecord.create!(game_record_id: @id, pit: "zz")
          end
        end
      rescue => e
        errors << "#{e.class}: #{e.cause&.class}: #{e.message[0, 90]}"
      end
    end.each(&:join)
    names = []
    names << errors.pop until errors.empty?
    puts "\nsaved: #{MoveRecord.where(pit: 'zz').count}, errors: #{names.tally}"
    assert_empty names
  end
end
