class CreateCryptics < ActiveRecord::Migration[8.1]
  def change
    create_table :cryptics do |t|
      t.string :source_id, null: false
      t.text :statement, null: false
      t.string :enumeration, null: false
      t.string :answer, null: false
      t.json :definitions, null: false, default: []
      t.json :indicators, null: false, default: []
      t.json :material, null: false, default: []
      t.string :kind, null: false
      t.string :difficulty, null: false
      t.text :help
      t.text :explanation
      t.string :author
      t.string :origin, null: false, default: "catedra"
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :cryptics, :source_id, unique: true
    add_check_constraint :cryptics,
                     "difficulty IN ('facil', 'medio', 'avanzado')",
                     name: "cryptics_difficulty_check"
    add_check_constraint :cryptics,
                     "kind IN ('anagrama', 'oculta', 'charada', 'contenedor', 'inversion', 'supresion', 'homofono', 'doble_definicion', 'iniciales', 'finales', 'sustitucion', 'simbolos', 'combinada')",
                     name: "cryptics_kind_check"
    add_check_constraint :cryptics,
                     "origin IN ('catedra', 'propio')",
                     name: "cryptics_origin_check"
  end
end
