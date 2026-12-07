class Game < ApplicationRecord
  MAX_ATTEMPTS = 5
  MAX_HINTS = 4
  # 1. Asociaciones
  belongs_to :player
  belongs_to :cryptic
  # 2. Scopes (filtros reutilizables por estado)
  scope :en_curso, -> { where(solved_at: nil, gave_up_at: nil) }
  scope :resueltas, -> { where.not(solved_at: nil) }
  scope :rendidas, -> { where.not(gave_up_at: nil) }
  # 3. Validaciones
  validates :cryptic_id, uniqueness: { scope: :player_id, message: "ya fue jugado por este jugador" }
  validates :attempts_count, numericality: { only_integer: true, in: 0..MAX_ATTEMPTS }
  validates :hints_used, numericality: { only_integer: true, in: 0..MAX_HINTS }
  validates :points, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :cannot_be_solved_and_given_up
  # 4. Métodos de estado
  def en_curso?
    solved_at.nil? && gave_up_at.nil?
  end

  def started?
    started_at.present?
  end

  def resuelta?
    solved_at.present?
  end
  def rendida?
    gave_up_at.present?
  end
  def intentos_restantes
    MAX_ATTEMPTS - attempts_count
  end
  # 5. Tiempo transcurrido calculado en el servidor (en segundos)
  def tiempo_transcurrido
    return 0 if started_at.nil?
    fin = solved_at || gave_up_at || Time.current
    (fin - started_at).to_i
  end
  private
  def cannot_be_solved_and_given_up
    if solved_at.present? && gave_up_at.present?
      errors.add(:base, "Una partida no puede estar resuelta y rendida a la vez")
    end
  end
end
