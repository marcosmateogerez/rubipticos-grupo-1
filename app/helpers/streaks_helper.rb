module StreaksHelper
  DAY_ABBREVIATIONS = %w[Dom Lun Mar Mié Jue Vie Sáb].freeze

  DIFFICULTY_BADGE_CLASSES = {
    "facil"    => "bg-success-subtle text-success border border-success-subtle",
    "medio"    => "bg-warning-subtle text-warning-emphasis border border-warning-subtle",
    "avanzado" => "bg-danger-subtle text-danger border border-danger-subtle"
  }.freeze

  def spanish_day_abbr(date)
    DAY_ABBREVIATIONS[date.wday]
  end

  def streak_difficulty_label(difficulty)
    key = difficulty.to_s.downcase
    LeaderboardQuery::DIFFICULTY_LABELS.fetch(key, difficulty.to_s.capitalize)
  end

  def streak_difficulty_badge_class(difficulty)
    DIFFICULTY_BADGE_CLASSES.fetch(difficulty.to_s.downcase, "badge-subtle-neutral")
  end

  # Evita revelar la Pista #1 (Tipo) si la partida sigue en curso y aún no pidió pistas.
  def streak_game_kind_label(game)
    if game.en_curso? && game.hints_used.zero?
      "Oculto (en curso)"
    else
      kind_key = game.cryptic&.kind.to_s.downcase
      GameStatistics::KIND_LABELS.fetch(kind_key, kind_key.capitalize)
    end
  end

  def streak_game_status_badge(game)
    if game.resuelta?
      [ "Resuelta", "bg-success-subtle text-success border border-success-subtle" ]
    elsif game.rendida?
      label = game.attempts_count >= Game::MAX_ATTEMPTS ? "Sin intentos" : "Rendida"
      [ label, "badge-subtle-neutral" ]
    else
      [ "En curso", "bg-warning-subtle text-warning-emphasis border border-warning-subtle" ]
    end
  end

  def streak_game_duration_label(game)
    return "En curso" if game.en_curso?

    LeaderboardQuery.format_duration(game.tiempo_transcurrido)
  end
end

