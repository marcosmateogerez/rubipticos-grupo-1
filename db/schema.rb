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

ActiveRecord::Schema[8.1].define(version: 2026_11_27_003813) do
  create_table "blocked_names", force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "LOWER(name)", name: "index_blocked_names_on_lower_name", unique: true
    t.check_constraint "LENGTH(TRIM(name)) >= 1", name: "blocked_names_name_not_empty_check"
  end

  create_table "cryptics", force: :cascade do |t|
    t.string "source_id", null: false
    t.text "statement", null: false
    t.string "enumeration", null: false
    t.string "answer", null: false
    t.json "definitions", default: [], null: false
    t.json "indicators", default: [], null: false
    t.json "material", default: [], null: false
    t.string "kind", null: false
    t.string "difficulty", null: false
    t.text "help"
    t.text "explanation"
    t.string "author"
    t.string "origin", default: "catedra", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["source_id"], name: "index_cryptics_on_source_id", unique: true
    t.check_constraint "difficulty IN ('facil', 'medio', 'avanzado')", name: "cryptics_difficulty_check"
    t.check_constraint "kind IN ('anagrama', 'oculta', 'charada', 'contenedor', 'inversion', 'supresion', 'homofono', 'doble_definicion', 'iniciales', 'finales', 'sustitucion', 'simbolos', 'combinada')", name: "cryptics_kind_check"
    t.check_constraint "origin IN ('catedra', 'propio')", name: "cryptics_origin_check"
  end

  create_table "games", force: :cascade do |t|
    t.integer "player_id", null: false
    t.integer "cryptic_id", null: false
    t.datetime "started_at", null: false
    t.datetime "solved_at"
    t.datetime "gave_up_at"
    t.integer "attempts_count", default: 0, null: false
    t.integer "hints_used", default: 0, null: false
    t.integer "points", default: 0, null: false
    t.boolean "daily", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cryptic_id"], name: "index_games_on_cryptic_id"
    t.index ["player_id", "cryptic_id"], name: "index_games_on_player_id_and_cryptic_id", unique: true
    t.index ["player_id"], name: "index_games_on_player_id"
    t.check_constraint "attempts_count BETWEEN 0 AND 5", name: "games_attempts_count_check"
    t.check_constraint "hints_used BETWEEN 0 AND 4", name: "games_hints_used_check"
    t.check_constraint "points >= 0", name: "games_points_non_negative_check"
  end

  create_table "players", force: :cascade do |t|
    t.string "name", null: false
    t.string "token", null: false
    t.boolean "blocked", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "LOWER(name)", name: "index_players_on_lower_name", unique: true
    t.index ["token"], name: "index_players_on_token", unique: true
    t.check_constraint "LENGTH(name) BETWEEN 3 AND 20 AND name = TRIM(name)", name: "players_name_length_and_trim_check"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "sync_runs", force: :cascade do |t|
    t.integer "user_id"
    t.string "version"
    t.string "status", null: false
    t.integer "created_count", default: 0, null: false
    t.integer "updated_count", default: 0, null: false
    t.integer "deactivated_count", default: 0, null: false
    t.integer "rejected_count", default: 0, null: false
    t.json "error_details", default: [], null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sync_runs_on_user_id"
    t.check_constraint "status IN ('exitosa', 'sin_cambios', 'error')", name: "sync_runs_status_check"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "games", "cryptics"
  add_foreign_key "games", "players"
  add_foreign_key "sessions", "users"
  add_foreign_key "sync_runs", "users"
end
