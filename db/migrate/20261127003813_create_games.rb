class CreateGames < ActiveRecord::Migration[8.1]
  def change
    create_table :games do |t|
      t.references :player, null: false, foreign_key: true
      t.references :cryptic, null: false, foreign_key: true
      t.datetime :started_at, null: false
      t.datetime :solved_at
      t.datetime :gave_up_at
      t.integer :attempts_count, null: false, default: 0
      t.integer :hints_used, null: false, default: 0
      t.integer :points, null: false, default: 0
      t.boolean :daily, null: false, default: false
      t.timestamps
    end
    add_index :games, [ :player_id, :cryptic_id ], unique: true
    add_check_constraint :games, "attempts_count BETWEEN 0 AND 5", name: "games_attempts_count_check"
    add_check_constraint :games, "hints_used BETWEEN 0 AND 4", name: "games_hints_used_check"
    add_check_constraint :games, "points >= 0", name: "games_points_non_negative_check"
  end
end
