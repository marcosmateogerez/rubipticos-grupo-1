# Estadísticas de partidas por críptico: veces jugado, porcentaje resuelto y tiempo promedio.
# Hace UNA sola consulta agrupada para todos los crípticos de la página (evita N+1).
class CrypticStatsQuery
  SOLVE_SECONDS = "(julianday(solved_at) - julianday(started_at)) * 86400".freeze  # Segundos entre inicio y resolución. (misma que en GameStatistics)

  def self.call(cryptic_ids)
    new(cryptic_ids).call
  end

  def initialize(cryptic_ids)
    @cryptic_ids = cryptic_ids
  end

  # Un críptico sin partidas no aparece en el Hash.
  def call
    rows.map { |row| [ row.cryptic_id, stats_for(row) ] }.to_h
  end

  private

  def rows
    Game.where(cryptic_id: @cryptic_ids)
        .group(:cryptic_id)
        .select(
          :cryptic_id,
          "COUNT(*) AS played_count",
          "SUM(CASE WHEN solved_at IS NOT NULL THEN 1 ELSE 0 END) AS solved_count",
          "AVG(CASE WHEN solved_at IS NOT NULL THEN #{SOLVE_SECONDS} END) AS avg_seconds"
        )
  end

  def stats_for(row)
    played = row.played_count.to_i
    {
      played: played,
      solve_rate: (row.solved_count.to_i * 100.0 / played).round(1),
      avg_seconds: row.avg_seconds&.round
    }
  end
end
