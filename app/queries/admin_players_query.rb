# Consulta para el listado administrativo de jugadores con su puntaje, crípticos resueltos y rachas.
class AdminPlayersQuery
  STATUSES = %w[todos activos bloqueados].freeze
  STATUS_LABELS = {
    "todos"      => "Todos",
    "activos"    => "Activos",
    "bloqueados" => "Bloqueados"
  }.freeze

  Row = Data.define(
    :player,
    :points,
    :solved_count,
    :current_streak,
    :best_streak,
    :highest_badge
  )

  attr_reader :status, :search

  def initialize(status: "todos", search: nil)
    @status = normalize_status(status)
    @search = search.to_s.strip
  end

  def rows
    @rows ||= build_rows
  end

  def counts
    @counts ||= {
      total: Player.count,
      active: Player.active.count,
      blocked: Player.blocked.count,
      blocked_names: BlockedName.count
    }
  end

  def leaderboard_reset_at
    return @leaderboard_reset_at if defined?(@leaderboard_reset_at)

    @leaderboard_reset_at = GameSetting.find_by(id: 1)&.leaderboard_reset_at
  end

  private

    def normalize_status(value)
      cleaned = value.to_s.strip.downcase
      STATUSES.include?(cleaned) ? cleaned : "todos"
    end

    def filtered_players_scope
      scope = Player.all
      case @status
      when "activos"
        scope = scope.active
      when "bloqueados"
        scope = scope.blocked
      end

      if @search.present?
        sanitized = ActiveRecord::Base.sanitize_sql_like(@search.downcase, "\\")
        scope = scope.where("LOWER(players.name) LIKE ? ESCAPE '\\'", "%#{sanitized}%")
      end

      scope
    end

    def build_rows
      players = filtered_players_scope
                  .joins("LEFT OUTER JOIN games ON games.player_id = players.id AND games.solved_at IS NOT NULL")
                  .group("players.id")
                  .select(
                    "players.*",
                    "COALESCE(SUM(games.points), 0) AS total_points",
                    "COUNT(games.id) AS solved_games_count"
                  )
                  .order(Arel.sql("total_points DESC, solved_games_count DESC, players.created_at DESC"))
                  .to_a

      return [] if players.empty?

      streaks_by_player = StreakCalculator.calcular_para_jugadores(players.map(&:id))

      players.map do |player|
        streak_data = streaks_by_player.fetch(player.id, { actual: 0, mejor: 0 })
        Row.new(
          player: player,
          points: player.read_attribute(:total_points).to_i,
          solved_count: player.read_attribute(:solved_games_count).to_i,
          current_streak: streak_data[:actual],
          best_streak: streak_data[:mejor],
          highest_badge: LeaderboardQuery.badge_for(streak_data[:mejor])
        )
      end
    end
end
