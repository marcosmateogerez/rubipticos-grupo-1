# Consulta agregada para la tabla de posiciones pública (Esta semana, Histórico y Mejores rachas).
class LeaderboardQuery
  TABS = %w[semana historico rachas].freeze
  TAB_LABELS = {
    "semana"    => "Esta semana",
    "historico" => "Histórico",
    "rachas"    => "Mejores rachas"
  }.freeze

  DIFFICULTIES = %w[todas facil medio avanzado].freeze
  DIFFICULTY_LABELS = {
    "todas"    => "Todas",
    "facil"    => "Fácil",
    "medio"    => "Medio",
    "avanzado" => "Avanzado"
  }.freeze

  TOP_LIMIT = 20

  # Umbrales por defecto (1, 2, 4 y 10+ días).
  # Pueden sobreescribirse pasando `badge_tiers:` o delegando en `StreakCalculator.badge_for`.
  DEFAULT_BADGE_TIERS = [
    { key: "rubi",   name: "Rubí",   min_days: 10, multiplier: 1.50, icon: "bi-gem" },
    { key: "oro",    name: "Oro",    min_days: 4,  multiplier: 1.20, icon: "bi-trophy-fill" },
    { key: "plata",  name: "Plata",  min_days: 2,  multiplier: 1.10, icon: "bi-award-fill" },
    { key: "bronce", name: "Bronce", min_days: 1,  multiplier: 1.05, icon: "bi-award" }
  ].freeze

  Entry = Data.define(
    :position,
    :player_id,
    :name,
    :points,
    :solved_count,
    :avg_time_seconds,
    :formatted_avg_time,
    :no_hints_count,
    :no_hints_percentage,
    :current_streak,
    :best_streak,
    :highest_badge,
    :current_player
  ) do
    def current_player?
      current_player
    end
  end

  attr_reader :tab, :difficulty, :limit

  def self.format_duration(seconds)
    rounded = [ seconds.to_f.round, 0 ].max
    mins = rounded / 60
    secs = rounded % 60
    mins.positive? ? "#{mins}m #{secs}s" : "#{secs}s"
  end

  def self.badge_for(streak_days, tiers: nil)
    days = streak_days.to_i
    return nil if days < 1

    if tiers.nil? && defined?(StreakCalculator) && StreakCalculator.respond_to?(:badge_for)
      return StreakCalculator.badge_for(days)
    end

    ordered_tiers = Array(tiers.presence || DEFAULT_BADGE_TIERS).sort_by { |tier| -tier[:min_days].to_i }
    ordered_tiers.find { |tier| days >= tier[:min_days].to_i }
  end

  def initialize(tab: "semana", difficulty: "todas", current_player: nil, limit: TOP_LIMIT, badge_tiers: nil, reference_time: Time.current)
    @tab = normalize_tab(tab)
    @difficulty = points_tab? ? normalize_difficulty(difficulty) : "todas"
    @current_player_id = extract_active_player_id(current_player)
    @limit = [ limit.to_i, 1 ].max
    @badge_tiers = badge_tiers
    @reference_time = reference_time.in_time_zone
  end

  def points_tab?
    @tab != "rachas"
  end

  def all_entries
    @all_entries ||= build_entries
  end

  def top_entries
    all_entries.first(@limit)
  end
  alias_method :entries, :top_entries
  alias_method :call, :top_entries

  def current_player_entry
    return nil if @current_player_id.nil?

    @current_player_entry ||= all_entries.find(&:current_player?)
  end

  def current_player_outside_top?
    entry = current_player_entry
    entry.present? && entry.position > @limit
  end

  private

    def normalize_tab(value)
      cleaned = value.to_s.strip.downcase.tr("áéíóú", "aeiou")
      cleaned = "rachas" if cleaned == "mejores_rachas"
      TABS.include?(cleaned) ? cleaned : "semana"
    end

    def normalize_difficulty(value)
      cleaned = value.to_s.strip.downcase.tr("áéíóú", "aeiou")
      DIFFICULTIES.include?(cleaned) ? cleaned : "todas"
    end

    def extract_active_player_id(player_or_id)
      case player_or_id
      when Player
        player_or_id.blocked? ? nil : player_or_id.id
      when Integer
        player_or_id
      end
    end

    def data_available?
      conn = ActiveRecord::Base.connection
      %w[players games cryptics].all? { |table| conn.table_exists?(table) }
    end

    def leaderboard_reset_at
      return @leaderboard_reset_at if defined?(@leaderboard_reset_at)

      @leaderboard_reset_at =
        if defined?(GameSetting) && ActiveRecord::Base.connection.table_exists?("game_settings")
          GameSetting.find_by(id: 1)&.leaderboard_reset_at
        end
    end

    def effective_cutoff
      cutoffs = [ leaderboard_reset_at ]
      cutoffs << @reference_time.beginning_of_week(:monday) if @tab == "semana"
      cutoffs.compact.max
    end

    def filter_by_difficulty?
      points_tab? && @difficulty != "todas"
    end

    def build_entries
      return [] unless data_available?

      rows = fetch_aggregated_rows
      return [] if rows.empty?

      streaks_by_player = fetch_streaks_for(rows.map { |row| row.player_id.to_i })

      unranked = rows.map do |row|
        pid = row.player_id.to_i
        solved = row.solved_count.to_i
        no_hints = row.no_hints_count.to_i
        avg_secs = row.avg_seconds.to_f
        streak_data = streaks_by_player.fetch(pid, { current: 0, best: 0 })

        {
          player_id: pid,
          name: row.player_name,
          points: row.total_points.to_i,
          solved_count: solved,
          avg_time_seconds: avg_secs,
          formatted_avg_time: self.class.format_duration(avg_secs),
          no_hints_count: no_hints,
          no_hints_percentage: solved.positive? ? ((no_hints.to_f / solved) * 100.0).round(1) : 0.0,
          current_streak: streak_data[:current],
          best_streak: streak_data[:best],
          highest_badge: self.class.badge_for(streak_data[:best], tiers: @badge_tiers),
          current_player: pid == @current_player_id
        }
      end

      sort_rows(unranked).each_with_index.map do |attrs, index|
        Entry.new(position: index + 1, **attrs)
      end
    end

    def fetch_aggregated_rows
      scope = Player.active
                    .joins(games: :cryptic)
                    .where.not(games: { solved_at: nil })

      cutoff = effective_cutoff
      scope = scope.where("games.solved_at >= ?", cutoff) if cutoff.present?
      scope = scope.where(cryptics: { difficulty: @difficulty }) if filter_by_difficulty?

      scope
        .group("players.id", "players.name")
        .select(
          "players.id AS player_id",
          "players.name AS player_name",
          "COALESCE(SUM(games.points), 0) AS total_points",
          "COUNT(games.id) AS solved_count",
          "AVG(MAX((julianday(games.solved_at) - julianday(games.started_at)) * 86400.0, 0.0)) AS avg_seconds",
          "SUM(CASE WHEN games.hints_used = 0 THEN 1 ELSE 0 END) AS no_hints_count"
        )
        .to_a
    end

    def sort_rows(rows)
      if @tab == "rachas"
        rows.sort_by do |row|
          [
            -row[:current_streak],
            -row[:best_streak],
            -row[:points],
            row[:avg_time_seconds],
            row[:name].to_s.downcase
          ]
        end
      else
        rows.sort_by do |row|
          [
            -row[:points],
            row[:avg_time_seconds],
            -row[:solved_count],
            row[:name].to_s.downcase
          ]
        end
      end
    end

    def fetch_streaks_for(player_ids)
      return {} if player_ids.empty?

      if leaderboard_reset_at.nil? && defined?(StreakCalculator) && StreakCalculator.respond_to?(:stats_for_players)
        return StreakCalculator.stats_for_players(player_ids, reference_date: @reference_time.to_date)
      end

      scope = Game.resueltas.where(player_id: player_ids)
      scope = scope.where("solved_at >= ?", leaderboard_reset_at) if leaderboard_reset_at.present?

      dates_by_player = Hash.new { |hash, key| hash[key] = [] }
      scope.pluck(:player_id, :solved_at).each do |player_id, solved_at|
        dates_by_player[player_id.to_i] << solved_at.in_time_zone.to_date
      end

      today = @reference_time.to_date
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

      current =
        if valid_dates.last >= today - 1
          count_backward_streak(valid_dates)
        else
          0
        end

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
