class CreateSyncRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :sync_runs do |t|
      t.references :user, null: true, foreign_key: true
      t.string :version
      t.string :status, null: false
      t.integer :created_count, null: false, default: 0
      t.integer :updated_count, null: false, default: 0
      t.integer :deactivated_count, null: false, default: 0
      t.integer :rejected_count, null: false, default: 0
      t.json :error_details, null: false, default: []

      t.timestamps
    end
    add_check_constraint :sync_runs,
                     "status IN ('exitosa', 'sin_cambios', 'error')",
                     name: "sync_runs_status_check"
  end
end
