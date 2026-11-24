class SyncRun < ApplicationRecord
  belongs_to :user, optional: true

  enum :status, { exitosa: "exitosa", sin_cambios: "sin_cambios", error: "error" }, validate: true

  validates :created_count, :updated_count, :deactivated_count, :rejected_count,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
