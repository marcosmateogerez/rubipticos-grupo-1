# frozen_string_literal: true

# Servicio que calcula la racha (streak) de partidas resueltas por un jugador.
# Centraliza tanto el cálculo individual como el cálculo en lote para rankings
# y administración, aplicando la zona horaria local de Argentina y reiniciando
# la racha actual a 0 cuando transcurre al menos un día calendario sin jugar.
class StreakCalculator
  ARGENTINA_TIME_ZONE = "America/Argentina/Buenos_Aires"

  # @param player [Player] El jugador del que se quiere obtener la racha.
  # @param reference_date [Date, nil] Fecha de referencia opcional (por defecto hoy en Argentina).
  # @return [Hash] `{ actual: Integer, mejor: Integer }`
  def self.calcular(player, reference_date: nil)
    return { actual: 0, mejor: 0 } if player.nil?

    zone = Time.find_zone!(ARGENTINA_TIME_ZONE)
    dates = player.games.resueltas.pluck(:solved_at).map do |solved_at|
      solved_at.in_time_zone(zone).to_date
    end

    calcular_desde_fechas(dates, reference_date: reference_date)
  end

  # Calcula rachas en una sola consulta para múltiples jugadores (evita N+1 en tablas).
  # @param player_ids [Array<Integer>] IDs de jugadores a consultar.
  # @param since [Time, nil] Si se indica (p. ej. `leaderboard_reset_at`), filtra partidas desde esa marca.
  # @param reference_date [Date, nil] Fecha de referencia opcional (por defecto hoy en Argentina).
  # @return [Hash{Integer => Hash}] `{ player_id => { actual: Integer, mejor: Integer } }`
  def self.calcular_para_jugadores(player_ids, since: nil, reference_date: nil)
    ids = Array(player_ids).map(&:to_i).uniq
    return {} if ids.empty?

    zone = Time.find_zone!(ARGENTINA_TIME_ZONE)
    today = reference_date || Time.current.in_time_zone(zone).to_date

    scope = Game.resueltas.where(player_id: ids)
    scope = scope.where("solved_at >= ?", since) if since.present?

    dates_by_player = Hash.new { |hash, key| hash[key] = [] }
    scope.pluck(:player_id, :solved_at).each do |player_id, solved_at|
      dates_by_player[player_id.to_i] << solved_at.in_time_zone(zone).to_date
    end

    ids.index_with do |player_id|
      calcular_desde_fechas(dates_by_player[player_id], reference_date: today)
    end
  end

  # Calcula `{ actual:, mejor: }` a partir de una colección de fechas `Date` locales.
  def self.calcular_desde_fechas(dates, reference_date: nil)
    today = reference_date || Time.current.in_time_zone(ARGENTINA_TIME_ZONE).to_date
    valid_dates = Array(dates).select { |date| date <= today }.uniq.sort
    return { actual: 0, mejor: 0 } if valid_dates.empty?

    actual_streak = 0
    best_streak   = 0
    previous_date = nil

    valid_dates.each do |date|
      if previous_date && (date - previous_date == 1)
        actual_streak += 1
      else
        actual_streak = 1
      end

      best_streak = [ best_streak, actual_streak ].max
      previous_date = date
    end

    # Si pasó al menos un día completo sin jugar (no resolvió ni ayer ni hoy), se pierde la racha activa.
    actual_streak = 0 if valid_dates.last < today - 1

    { actual: actual_streak, mejor: best_streak }
  end
end
