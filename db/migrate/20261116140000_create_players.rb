class CreatePlayers < ActiveRecord::Migration[8.1]
  def change
    create_table :players do |t|
      t.string :name, null: false
      t.string :token, null: false
      t.boolean :blocked, null: false, default: false

      t.timestamps
    end

    add_index :players, :token, unique: true
    add_index :players, "LOWER(name)", unique: true, name: "index_players_on_lower_name"
    add_check_constraint :players,
                         "LENGTH(name) BETWEEN 3 AND 20 AND name = TRIM(name)",
                         name: "players_name_length_and_trim_check"
  end
end
