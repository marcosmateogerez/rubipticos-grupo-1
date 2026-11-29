module LeaderboardsHelper
  BADGE_STYLE_KEYS = %w[rubi oro plata bronce].freeze

  def format_leaderboard_percentage(value)
    numeric = value.to_f
    formatted = (numeric % 1).zero? ? numeric.to_i.to_s : format("%.1f", numeric).tr(".", ",")
    "#{formatted}%"
  end

  def leaderboard_tab_params(leaderboard, target_tab)
    params_hash = { tab: target_tab }
    if target_tab != "rachas" && leaderboard.difficulty != "todas"
      params_hash[:difficulty] = leaderboard.difficulty
    end
    params_hash
  end

  def streak_badge_css_class(badge)
    key = badge[:key].to_s.downcase
    BADGE_STYLE_KEYS.include?(key) ? "streak-badge-#{key}" : "badge-subtle-neutral"
  end
end
