# Resumen de racha diaria, factor multiplicador, insignias, actividad reciente e historial del jugador.
class PlayerStreakSummary
  ARGENTINA_TIME_ZONE = "America/Argentina/Buenos_Aires"
  RECENT_DAYS_COUNT = 14
  BASE_MULTIPLIER = 1.0
  DAILY_STEP = 0.05
  MAX_MULTIPLIER = 1.5

  DayActivity = Data.define(:date, :solved_count, :points, :today) do
    def today?
      today
    end

    def active?
      solved_count.positive?
    end
  end

  attr_reader :player, :current_streak, :best_streak, :total_points, :total_solved, :recent_days, :games_history

  def initialize(player, badge_tiers: nil, activity_days: RECENT_DAYS_COUNT)
    @player = player
    @badge_tiers = badge_tiers
    @activity_days = [ activity_days.to_i, 1 ].max
    @zone = Time.find_zone!(ARGENTINA_TIME_ZONE)
    compute_summary!
  end

  def solved_today?
    @solved_today
  end

  def active_multiplier
    [ BASE_MULTIPLIER + (DAILY_STEP * @current_streak), MAX_MULTIPLIER ].min.round(2)
  end

  def formatted_multiplier
    format("%.2fx", active_multiplier).tr(".", ",")
  end

  def highest_badge
    LeaderboardQuery.badge_for(@best_streak, tiers: @badge_tiers)
  end

  def next_badge
    ordered_ascending = Array(@badge_tiers.presence || LeaderboardQuery::DEFAULT_BADGE_TIERS)
                          .sort_by { |tier| tier[:min_days].to_i }
    ordered_ascending.find { |tier| @best_streak < tier[:min_days].to_i }
  end

  def days_to_next_badge
    target = next_badge
    return 0 if target.nil?

    [ target[:min_days].to_i - @best_streak, 0 ].max
  end

  private

    def compute_summary!
      @games_history = load_games_history
      now = Time.current.in_time_zone(@zone)
      today = now.to_date

      solved_games = @games_history.select { |game| game.resuelta? && game.solved_at <= now }
      @total_solved = solved_games.size
      @total_points = solved_games.sum(&:points)

      solved_by_date = solved_games.group_by { |game| game.solved_at.in_time_zone(@zone).to_date }
      last_solved_date = solved_by_date.keys.max

      @solved_today = solved_by_date.key?(today)
      @current_streak, @best_streak = resolve_streaks(last_solved_date, today)
      @recent_days = build_recent_days(solved_by_date, today)
    end

    def load_games_history
      return [] if @player.nil? || !data_available?

      @player.games.includes(:cryptic).order(started_at: :desc, id: :desc).to_a
    end

    def data_available?
      conn = ActiveRecord::Base.connection
      %w[players games cryptics].all? { |table| conn.table_exists?(table) }
    end

    def resolve_streaks(last_solved_date, today)
      return [ 0, 0 ] if @player.nil? || last_solved_date.nil?

      streak_data = StreakCalculator.calcular(@player)
      best = streak_data[:mejor].to_i
      # Si pasó al menos un día completo sin resolver crípticos (no jugó ni ayer ni hoy), la racha activa cae a 0.
      current = last_solved_date >= today - 1 ? streak_data[:actual].to_i : 0

      [ current, best ]
    end

    def build_recent_days(solved_by_date, today)
      start_date = today - (@activity_days - 1).days
      (start_date..today).map do |date|
        day_games = solved_by_date.fetch(date, [])
        DayActivity.new(
          date: date,
          solved_count: day_games.size,
          points: day_games.sum(&:points),
          today: date == today
        )
      end
    end
end
