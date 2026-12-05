class CreateGameRecords < ActiveRecord::Migration[7.2]
  def change
    create_table :game_records do |t|
      t.string :starter
      t.string :north_seeds
      t.string :south_seeds
    end
  end
end
