class CreateGameSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :game_settings do |t|
      t.string :source_url, null: false
      t.text :welcome_text, null: false, default: ""
      t.string :last_synced_version
      t.datetime :leaderboard_reset_at
      t.timestamps
    end
    add_check_constraint :game_settings, "id = 1", name: "game_settings_single_row_check"
    add_check_constraint :game_settings, "source_url LIKE 'http://%' OR source_url LIKE 'https://%'",
                         name: "game_settings_source_url_check"
  end
end
