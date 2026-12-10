class CreatePlayers < ActiveRecord::Migration[7.2]
  def change
    create_table :players do |t|
      t.string :username, null:false
      t.string :password, null:false

      t.timestamps
    end
    add_index :players, :username, unique: true
  end
end
