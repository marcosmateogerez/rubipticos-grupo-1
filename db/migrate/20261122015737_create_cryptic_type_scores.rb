class CreateCrypticTypeScores < ActiveRecord::Migration[8.1]
  def change
    create_table :cryptic_type_scores do |t|
      t.string :kind, null: false
      t.integer :points, null: false, default: 100
      t.timestamps
    end
    add_index :cryptic_type_scores, :kind, unique: true
    add_check_constraint :cryptic_type_scores, "points BETWEEN 10 AND 1000",
                         name: "cryptic_type_scores_points_range_check"
    add_check_constraint :cryptic_type_scores,
                         "kind IN ('anagrama', 'oculta', 'charada', 'contenedor', 'inversion', 'supresion', 'homofono', 'doble_definicion', 'iniciales', 'finales', 'sustitucion', 'simbolos', 'combinada')",
                         name: "cryptic_type_scores_kind_check"
  end
end
