class CrypticTypeScore < ApplicationRecord
  KINDS = %w[anagrama oculta charada contenedor inversion supresion homofono
             doble_definicion iniciales finales sustitucion simbolos combinada].freeze

  validates :kind, presence: true, inclusion: { in: KINDS }, uniqueness: true
  validates :points, presence: true,
                     numericality: { only_integer: true, greater_than_or_equal_to: 10, less_than_or_equal_to: 1000 }

  # Lo usa el ScoreCalculator de Salvador
  def self.points_for(kind)
    find_by!(kind: kind).points
  end
end
