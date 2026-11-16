class Player < ApplicationRecord
  NAME_MIN_LENGTH = 3
  NAME_MAX_LENGTH = 20

  has_secure_token :token
  has_many :games

  alias_attribute :nombre, :name

  before_destroy :destroy_games_if_available

  scope :active, -> { where(blocked: false) }
  scope :blocked, -> { where(blocked: true) }
  scope :matching_name_ci, ->(value) { where("LOWER(name) = LOWER(?)", value.to_s.strip) }

  validates :name, presence: { message: "No puede estar en blanco" }
  validate :name_without_surrounding_spaces
  validates :name,
            length: {
              minimum: NAME_MIN_LENGTH,
              maximum: NAME_MAX_LENGTH,
              too_short: "Debe tener al menos %{count} caracteres",
              too_long: "No puede tener más de %{count} caracteres"
            },
            allow_blank: true
  validates :name,
            uniqueness: { case_sensitive: false, message: "Ya está en uso" },
            allow_blank: true
  validate :name_not_in_blocked_list

  def self.name_available?(candidate, excluding_id: nil)
    cleaned = candidate.to_s.strip
    return false if cleaned.length < NAME_MIN_LENGTH || cleaned.length > NAME_MAX_LENGTH
    return false if BlockedName.blocked?(cleaned)

    relation = matching_name_ci(cleaned)
    relation = relation.where.not(id: excluding_id) if excluding_id.present?
    !relation.exists?
  end

  def name_taken?
    errors.of_kind?(:name, :taken)
  end

  def block!
    transaction do
      update_column(:blocked, true)
      BlockedName.block!(name)
    end
  end

  def unblock!
    transaction do
      update_column(:blocked, false)
      BlockedName.matching_ci(name).delete_all
    end
  end

  private

    def name_without_surrounding_spaces
      return if name.nil? || name.empty?

      if name != name.strip
        errors.add(:name, "No puede tener espacios al principio ni al final")
      end
    end

    def name_not_in_blocked_list
      return if name.blank?

      if BlockedName.blocked?(name)
        errors.add(:name, "No está disponible porque fue bloqueado por un administrador")
      end
    end

    def destroy_games_if_available
      return unless defined?(Game) && self.class.connection.table_exists?("games")

      games.destroy_all
    end
end
