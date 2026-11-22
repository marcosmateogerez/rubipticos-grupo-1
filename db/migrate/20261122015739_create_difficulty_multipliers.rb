class CreateDifficultyMultipliers < ActiveRecord::Migration[8.1]
  def change
    create_table :difficulty_multipliers do |t|
      t.string :difficulty, null: false
      t.decimal :multiplier, precision: 3, scale: 2, null: false, default: 1
      t.timestamps
    end
    add_index :difficulty_multipliers, :difficulty, unique: true
    add_check_constraint :difficulty_multipliers, "multiplier > 0 AND multiplier <= 5",
                        name: "difficulty_multipliers_range_check"
    add_check_constraint :difficulty_multipliers, "difficulty IN ('facil', 'medio', 'avanzado')",
                         name: "difficulty_multipliers_difficulty_check"
  end
end
