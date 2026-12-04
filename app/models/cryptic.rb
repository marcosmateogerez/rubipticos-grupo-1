class Cryptic < ApplicationRecord
  scope :active, -> { where(active: true) }
  scope :by_difficulty, ->(difficulty) { where(difficulty: difficulty) }
  scope :by_kind, ->(kind) { where(kind: kind) }
  scope :not_played_by, ->(player) { where.not(id: player.games.select(:cryptic_id)) }

  has_many :games, dependent: :restrict_with_error

  validates :source_id, :statement, :answer, :enumeration, presence: true
  validates :source_id, uniqueness: true
  validates :active, inclusion: { in: [ true, false ] }
  validates :deactivated_by_sync, inclusion: { in: [ true, false ] }

  enum :difficulty, { facil: "facil", medio: "medio", avanzado: "avanzado" }, validate: true
  enum :origin, { catedra: "catedra", propio: "propio" }, validate: true
  enum :kind, {
  anagrama: "anagrama", oculta: "oculta", charada: "charada",
  contenedor: "contenedor", inversion: "inversion", supresion: "supresion",
  homofono: "homofono", doble_definicion: "doble_definicion",
  iniciales: "iniciales", finales: "finales", sustitucion: "sustitucion",
  simbolos: "simbolos", combinada: "combinada"
}, validate: true

validate :enumeration_matches_answer
validate :fragments_in_statement
validate :tiene_doble_definicion
validates_with WordplayValidator

  # Activar o desactivar a mano desde el panel. deactivated_by_sync queda en false
  # para que el sincronizador no lo reactive solo en la próxima sincronización.
  def activate!
    update!(active: true, deactivated_by_sync: false)
  end

  def deactivate!
    update!(active: false, deactivated_by_sync: false)
  end

  # ransack: únicamente estos atributos se pueden usar como filtro desde la URL
  def self.ransackable_attributes(_auth_object = nil)
    %w[active difficulty kind origin]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

private
  def enumeration_matches_answer
    return if enumeration.blank? || answer.blank?

    expected =  enumeration.scan(/\d+/).map(&:to_i).sum
    actual = TextNormalizer.normalize(answer).length

    errors.add(:enumeration, "no coincide con el largo de la respuesta") if expected != actual
  end

  def fragments_in_statement
    return if statement.blank?

    fragments = definitions + indicators + material
    missing = fragments.reject { |f| statement.include?(f) }

    errors.add(:statement, "no contiene: #{missing.join(', ')}") if missing.any?
  end

  def tiene_doble_definicion
    return unless doble_definicion?

    errors.add(:definitions, "una doble definición debe tener exactamente 2 definiciones") if definitions.size != 2
  end
end
