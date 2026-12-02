# Actualiza los puntos por tipo y los multiplicadores de dificultad.
# Guarda todo o nada -> si un valor es inválido, no se guarda ninguno.
class ScoringUpdater
  attr_reader :cryptic_type_scores, :difficulty_multipliers

  # points:      { "id" => { "points" => "120" }, ... }
  # multipliers: { "id" => { "multiplier" => "1.5" }, ... }
  def initialize(points: {}, multipliers: {})
    @cryptic_type_scores = CrypticTypeScore.ordered.to_a
    @difficulty_multipliers = DifficultyMultiplier.ordered.to_a
    @points = points
    @multipliers = multipliers
  end

  def call
    assign_values
    return false unless all_valid?

    ActiveRecord::Base.transaction do
      records.each(&:save!)
    end
    true
  end

  private

  def assign_values
    @cryptic_type_scores.each do |score|
      new_value = @points.dig(score.id.to_s, "points")
      score.points = new_value unless new_value.nil?
    end

    @difficulty_multipliers.each do |multiplier|
      new_value = @multipliers.dig(multiplier.id.to_s, "multiplier")
      multiplier.multiplier = new_value unless new_value.nil?
    end
  end

  # Valida todos, sin cortar en el primero, para mostrar todos los errores juntos
  def all_valid?
    records.map(&:valid?).all?
  end

  def records
    @cryptic_type_scores + @difficulty_multipliers
  end
end
