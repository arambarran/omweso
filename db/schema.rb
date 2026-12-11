# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_12_10_230000) do
  create_table "game_records", force: :cascade do |t|
    t.string "starter"
    t.string "north_seeds"
    t.string "south_seeds"
    t.integer "north_player_id"
    t.integer "south_player_id"
    t.datetime "north_last_seen_at"
    t.datetime "south_last_seen_at"
    t.index ["north_player_id"], name: "index_game_records_on_north_player_id"
    t.index ["south_player_id"], name: "index_game_records_on_south_player_id"
  end

  create_table "move_records", force: :cascade do |t|
    t.integer "game_record_id", null: false
    t.string "pit", null: false
    t.string "directions"
    t.index ["game_record_id"], name: "index_move_records_on_game_record_id"
  end

  create_table "players", force: :cascade do |t|
    t.string "username", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["username"], name: "index_players_on_username", unique: true
  end

  add_foreign_key "game_records", "players", column: "north_player_id"
  add_foreign_key "game_records", "players", column: "south_player_id"
  add_foreign_key "move_records", "game_records"
end
