class BlockedName < ApplicationRecord
  normalizes :name, with: ->(value) { value.to_s.strip }

  validates :name,
            presence: { message: "No puede estar en blanco" },
            uniqueness: { case_sensitive: false, message: "Ya se encuentra bloqueado" }

  scope :matching_ci, ->(value) { where("LOWER(name) = LOWER(?)", value.to_s.strip) }

  def self.blocked?(candidate)
    cleaned = candidate.to_s.strip
    return false if cleaned.blank?

    matching_ci(cleaned).exists?
  end

  def self.block!(candidate)
    cleaned = candidate.to_s.strip
    return if cleaned.blank?

    matching_ci(cleaned).first_or_create!(name: cleaned)
  end
end
