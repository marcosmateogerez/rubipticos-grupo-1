# Consulta para el listado administrativo de jugadores con su puntaje, crípticos resueltos y rachas.
class AdminPlayersQuery
  ARGENTINA_TIME_ZONE = "America/Argentina/Buenos_Aires"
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
    @zone = Time.find_zone!(ARGENTINA_TIME_ZONE)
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

      streaks_by_player = fetch_streaks_for(players.map(&:id))

      players.map do |player|
        streak_data = streaks_by_player.fetch(player.id, { current: 0, best: 0 })
        Row.new(
          player: player,
          points: player.read_attribute(:total_points).to_i,
          solved_count: player.read_attribute(:solved_games_count).to_i,
          current_streak: streak_data[:current],
          best_streak: streak_data[:best],
          highest_badge: LeaderboardQuery.badge_for(streak_data[:best])
        )
      end
    end

    def fetch_streaks_for(player_ids)
      dates_by_player = Hash.new { |hash, key| hash[key] = [] }
      Game.resueltas.where(player_id: player_ids).pluck(:player_id, :solved_at).each do |player_id, solved_at|
        dates_by_player[player_id.to_i] << solved_at.in_time_zone(@zone).to_date
      end

      today = Time.current.in_time_zone(@zone).to_date
      dates_by_player.transform_values do |dates|
        calculate_streaks_from_dates(dates, today)
      end
    end

    def calculate_streaks_from_dates(dates, today)
      valid_dates = dates.select { |date| date <= today }.uniq.sort
      return { current: 0, best: 0 } if valid_dates.empty?

      best = 1
      running = 1
      valid_dates.each_cons(2) do |prev_date, next_date|
        if next_date == prev_date + 1
          running += 1
          best = running if running > best
        else
          running = 1
        end
      end

      current = valid_dates.last >= today - 1 ? count_backward_streak(valid_dates) : 0
      { current: current, best: best }
    end

    def count_backward_streak(sorted_dates)
      streak = 1
      index = sorted_dates.length - 1
      while index.positive? && sorted_dates[index] - 1 == sorted_dates[index - 1]
        streak += 1
        index -= 1
      end
      streak
    end
end
