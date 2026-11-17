class CreateBlockedNames < ActiveRecord::Migration[8.1]
  def change
    create_table :blocked_names do |t|
      t.string :name, null: false

      t.timestamps
    end

    add_index :blocked_names, "LOWER(name)", unique: true, name: "index_blocked_names_on_lower_name"
    add_check_constraint :blocked_names,
                         "LENGTH(TRIM(name)) >= 1",
                         name: "blocked_names_name_not_empty_check"
  end
end
