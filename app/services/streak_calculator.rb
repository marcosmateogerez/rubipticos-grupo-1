# frozen_string_literal: true

# Servicio que calcula la racha (streak) de partidas resueltas por un jugador.
# La racha se define como la cantidad de días consecutivos en los que el
# jugador ha solucionado al menos una partida. También se calcula la mejor
# racha histórica.
#
# Por qué usamos este enfoque:
# - Centralizamos la lógica de cálculo en un solo lugar (principio DRY).
# - El modelo `Game` ya cuenta con el scope `resueltas` que nos da solo
#   las partidas con `solved_at` poblado, por lo que no hay que filtrar
#   manualmente.
# - Convertimos los timestamps a la zona horaria de Argentina
#   (America/Argentina/Buenos_Aires) para que la racha coincida con el día
#   local del jugador.
# - Devolvemos un hash `{ actual: N, mejor: M }` para que el controlador
#   pueda usar fácilmente la racha actual en el cálculo de puntaje.
class StreakCalculator
  # @param player [Player] El jugador del que queremos obtener la racha.
  # @return [Hash] Hash con las claves :actual (racha actual) y :mejor (mejor racha).
  def self.calcular(player)
    # 1️⃣ Obtener todas las partidas resueltas del jugador, ordenadas por fecha.
    solved_games = player.games.resueltas.order(:solved_at)
    # 2️⃣ Convertir cada `solved_at` a la fecha local de Argentina y eliminar
    #    repeticiones (en caso de que el jugador haya ganado más de una partida
    #    el mismo día). `uniq` y `sort` garantizan un conjunto ordenado.
    dates = solved_games.map do |game|
      game.solved_at.in_time_zone("America/Argentina/Buenos_Aires").to_date
    end.uniq.sort
    # Si el jugador nunca resolvió una partida, ambas rachas son 0.
    return { actual: 0, mejor: 0 } if dates.empty?
    # 3️⃣ Recorrer las fechas para contar días consecutivos.
    actual_streak = 0
    best_streak   = 0
    previous_date = nil
    dates.each do |date|
      if previous_date && (date - previous_date == 1)
        # Día siguiente → seguimos la racha.
        actual_streak += 1
      else
        # Se rompe la secuencia; comenzamos una nueva racha.
        actual_streak = 1
      end
      # Guardamos la racha máxima encontrada.
      best_streak = [ best_streak, actual_streak ].max
      previous_date = date
    end
    # 4️⃣ La racha actual ya está calculada en `actual_streak`. Si hoy no está
    #    presente en `dates`, el valor corresponde al último día jugado, que es
    #    lo que queremos (la racha se mantiene hasta que se rompe).
    { actual: actual_streak, mejor: best_streak }
  end
end
