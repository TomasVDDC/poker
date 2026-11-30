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

ActiveRecord::Schema[8.0].define(version: 2026_11_29_120000) do
  create_table "_litestream_lock", id: false, force: :cascade do |t|
    t.integer "id"
  end

  create_table "_litestream_seq", force: :cascade do |t|
    t.integer "seq"
  end

  create_table "clubs", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "share_token"
    t.string "currency", null: false
    t.index ["share_token"], name: "index_clubs_on_share_token", unique: true
  end

  create_table "game_logs", force: :cascade do |t|
    t.integer "game_id", null: false
    t.text "content", null: false
    t.decimal "chips_per_unit", precision: 10, scale: 2, default: "1.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["game_id"], name: "index_game_logs_on_game_id", unique: true
  end

  create_table "games", force: :cascade do |t|
    t.decimal "buy_in", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "club_id", null: false
    t.string "date", null: false
    t.index ["club_id"], name: "index_games_on_club_id"
  end

  create_table "player_sessions", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "game_id", null: false
    t.integer "player_id", null: false
    t.decimal "amount_in", precision: 10, scale: 2
    t.decimal "amount_out", precision: 10, scale: 2
    t.json "hand_stats"
    t.index ["game_id"], name: "index_player_sessions_on_game_id"
    t.index ["player_id"], name: "index_player_sessions_on_player_id"
  end

  create_table "player_sessions_pre_amounts", force: :cascade do |t|
    t.integer "player_session_id", null: false
    t.integer "number_of_buy_ins"
    t.float "winnings"
  end

  create_table "players", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "club_id", null: false
    t.index ["club_id"], name: "index_players_on_club_id"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "game_logs", "games"
  add_foreign_key "games", "clubs"
  add_foreign_key "player_sessions", "games"
  add_foreign_key "player_sessions", "players"
  add_foreign_key "players", "clubs"
  add_foreign_key "sessions", "users"
end
