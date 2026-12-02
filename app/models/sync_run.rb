class SyncRun < ApplicationRecord
  belongs_to :user, optional: true

  enum :status, { exitosa: "exitosa", sin_cambios: "sin_cambios", error: "error" }, validate: true

  STATUS_LABELS = { "exitosa" => "Exitosa", "sin_cambios" => "Sin cambios", "error" => "Error" }.freeze

  def status_label
    STATUS_LABELS.fetch(status, status)
  end

  validates :created_count, :updated_count, :deactivated_count, :rejected_count,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
