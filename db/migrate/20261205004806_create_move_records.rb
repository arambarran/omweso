class CreateMoveRecords < ActiveRecord::Migration[7.2]
  def change
    create_table :move_records do |t|
      t.references :game_record, null: false, foreign_key: true
      t.string :pit, null: false
      t.string :directions
    end
  end
end
