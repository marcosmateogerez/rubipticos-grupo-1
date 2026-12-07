class GameStatistics
  ALLOWED_DAYS = [ 7, 15, 30, 90 ].freeze

  KIND_LABELS = {
    "anagrama"         => "Anagrama",
    "oculta"           => "Oculta",
    "charada"          => "Charada",
    "contenedor"       => "Contenedor",
    "inversion"        => "Inversión",
    "supresion"        => "Supresión",
    "homofono"         => "Homófono",
    "doble_definicion" => "Doble definición",
    "iniciales"        => "Iniciales",
    "finales"          => "Finales",
    "sustitucion"      => "Sustitución",
    "simbolos"         => "Símbolos",
    "combinada"        => "Combinada"
  }.freeze

  DIFFICULTY_LABELS = {
    "facil"    => "Fácil",
    "medio"    => "Medio",
    "avanzado" => "Avanzado"
  }.freeze

  attr_reader :days

  def initialize(days: 30)
    parsed_days = days.to_i
    @days = ALLOWED_DAYS.include?(parsed_days) ? parsed_days : 30
  end

  def data_available?
    conn = ActiveRecord::Base.connection
    %w[games cryptics players].all? { |t| conn.table_exists?(t) } &&
      defined?(Game) && defined?(Cryptic) && defined?(Player)
  end

  # KPIs generales (histórico)
  def overview
    return empty_overview unless data_available?

    total_games  = Game.count
    solved_games = Game.where.not(solved_at: nil).count
    avg_seconds  = Game.where.not(solved_at: nil)
                       .where.not(started_at: nil)
                       .average("CAST((julianday(solved_at) - julianday(started_at)) * 86400 AS REAL)")
                       &.round || 0

    {
      total_games: total_games,
      solved_games: solved_games,
      solve_rate: total_games.positive? ? ((solved_games.to_f / total_games) * 100).round(1) : 0.0,
      avg_solve_seconds: avg_seconds,
      active_players: Player.where(blocked: false).count,
      active_cryptics: Cryptic.where(active: true).count
    }
  end

  # 1. Tipo de juego más jugado en los últimos X días (Enunciado)
  def most_played_kinds
    return { labels: [], total: [], solved: [] } unless data_available?

    rows = Game.joins(:cryptic)
               .where("games.started_at >= ?", cutoff_time)
               .group("cryptics.kind")
               .select(
                 "cryptics.kind AS kind",
                 "COUNT(games.id) AS total_count",
                 "SUM(CASE WHEN games.solved_at IS NOT NULL THEN 1 ELSE 0 END) AS solved_count"
               )
               .order("total_count DESC")

    {
      labels: rows.map { |r| KIND_LABELS.fetch(r.kind, r.kind.to_s.humanize) },
      total:  rows.map { |r| r.total_count.to_i },
      solved: rows.map { |r| r.solved_count.to_i }
    }
  end

  # 2. Porcentaje de crípticos resueltos por usuario (Enunciado)
  def player_solve_rates(limit: 10)
    return [] unless data_available?

    Player.where(blocked: false)
          .joins(:games)
          .group("players.id", "players.name")
          .select(
            "players.id",
            "players.name",
            "COUNT(games.id) AS played_count",
            "SUM(CASE WHEN games.solved_at IS NOT NULL THEN 1 ELSE 0 END) AS solved_count",
            "COALESCE(SUM(games.points), 0) AS total_points"
          )
          .having("COUNT(games.id) > 0")
          .order(Arel.sql("CAST(SUM(CASE WHEN games.solved_at IS NOT NULL THEN 1 ELSE 0 END) AS REAL) / COUNT(games.id) DESC, total_points DESC"))
          .limit(limit)
          .map do |p|
            played = p.played_count.to_i
            solved = p.solved_count.to_i
            {
              name: p.name,
              played: played,
              solved: solved,
              points: p.total_points.to_i,
              rate: played.positive? ? ((solved.to_f / played) * 100).round(1) : 0.0
            }
          end
  end

  # 3. Distribución de resultados por dificultad
  def difficulty_breakdown
    return { labels: [], solved: [], gave_up: [], in_progress: [] } unless data_available?

    rows = Game.joins(:cryptic)
               .group("cryptics.difficulty")
               .select(
                 "cryptics.difficulty AS difficulty",
                 "SUM(CASE WHEN games.solved_at IS NOT NULL THEN 1 ELSE 0 END) AS solved_count",
                 "SUM(CASE WHEN games.gave_up_at IS NOT NULL THEN 1 ELSE 0 END) AS gave_up_count",
                 "SUM(CASE WHEN games.solved_at IS NULL AND games.gave_up_at IS NULL THEN 1 ELSE 0 END) AS active_count"
               )

    ordered_keys = %w[facil medio avanzado]
    indexed = rows.index_by(&:difficulty)

    {
      labels:      ordered_keys.map { |k| DIFFICULTY_LABELS[k] },
      solved:      ordered_keys.map { |k| indexed[k]&.solved_count.to_i },
      gave_up:     ordered_keys.map { |k| indexed[k]&.gave_up_count.to_i },
      in_progress: ordered_keys.map { |k| indexed[k]&.active_count.to_i }
    }
  end

  # 4. Evolución diaria de partidas en los últimos X días
  def daily_activity
    return { labels: [], started: [], solved: [] } unless data_available?

    start_date = days.days.ago.to_date
    end_date   = Date.current

    started_by_day = Game.where(started_at: start_date.beginning_of_day..end_date.end_of_day)
                         .group("DATE(started_at)")
                         .count

    solved_by_day  = Game.where(solved_at: start_date.beginning_of_day..end_date.end_of_day)
                         .group("DATE(solved_at)")
                         .count

    dates = (start_date..end_date).to_a

    {
      labels:  dates.map { |d| d.strftime("%d/%m") },
      started: dates.map { |d| started_by_day[d.to_s].to_i },
      solved:  dates.map { |d| solved_by_day[d.to_s].to_i }
    }
  end

  # 5. Uso de pistas en partidas resueltas (0 a 4 pistas)
  def hints_distribution
    return { labels: [], counts: [] } unless data_available?

    grouped = Game.where.not(solved_at: nil).group(:hints_used).count

    {
      labels: (0..4).map { |n| n.zero? ? "Sin pistas (0)" : "#{n} #{n == 1 ? 'pista' : 'pistas'}" },
      counts: (0..4).map { |n| grouped[n].to_i }
    }
  end

  private

  def cutoff_time
    days.days.ago.beginning_of_day
  end

  def empty_overview
    {
      total_games: 0,
      solved_games: 0,
      solve_rate: 0.0,
      avg_solve_seconds: 0,
      active_players: 0,
      active_cryptics: 0
    }
  end
end
