class AddPlayersToGameRecords < ActiveRecord::Migration[7.2]
  def change
    add_reference :game_records, :north_player, foreign_key: { to_table: :players }
    add_reference :game_records, :south_player, foreign_key: { to_table: :players }
  end
end
