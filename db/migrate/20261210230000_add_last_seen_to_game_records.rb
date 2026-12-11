class AddLastSeenToGameRecords < ActiveRecord::Migration[7.2]
  def change
    add_column :game_records, :north_last_seen_at, :datetime
    add_column :game_records, :south_last_seen_at, :datetime
  end
end
