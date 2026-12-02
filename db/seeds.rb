# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

User.find_or_create_by!(email_address: "admin@rubipticos.test") do |user|
  user.password = "admin1234"
  user.role = "admin"
end

User.find_or_create_by!(email_address: "editor@rubipticos.test") do |user|
  user.password = "editor1234"
  user.role = "score_editor"
end

Cryptic.kinds.keys.each do |kind|
  CrypticTypeScore.find_or_create_by!(kind: kind) { |score| score.points = 100 }
end

{ "facil" => 1, "medio" => 2, "avanzado" => 3 }.each do |difficulty, value|
  DifficultyMultiplier.find_or_create_by!(difficulty: difficulty) { |m| m.multiplier = value }
end

setting = GameSetting.current
setting.update!(welcome_text: "Bienvenido a Rubípticos, el juego de crípticos en español.") if setting.welcome_text.blank?

# Catálogo de crípticos: se carga con el mismo sincronizador que usa el admin
run = CrypticSynchronizer.call
puts "Sincronización de crípticos: #{run.status} (versión #{run.version || '-'})"
puts "  creados: #{run.created_count}, actualizados: #{run.updated_count}, " \
     "desactivados: #{run.deactivated_count}, rechazados: #{run.rejected_count}"
run.error_details.each { |e| puts "  - #{e['id'] || 'error'}: #{e['reason']}" }

# -----------------------------------------------------------------------------
# Jugadores, nombres prohibidos y partidas de demostración (idempotente)
# -----------------------------------------------------------------------------
BlockedName.block!("InsultoDemo")

find_or_create_demo_player = lambda do |player_name|
  Player.matching_name_ci(player_name).first || Player.create!(name: player_name)
end

ensure_solved_demo_game = lambda do |player:, cryptic:, solved_at:, duration_seconds:, hints_used: 0, attempts_count: 1, points: nil, daily: false|
  return if cryptic.nil?

  game = Game.find_or_initialize_by(player: player, cryptic: cryptic)
  return unless game.new_record?

  computed_points = points || ScoreCalculator.calcular(
    cryptic,
    cryptic.difficulty,
    duration_seconds,
    hints_used,
    1,
    daily: daily
  )

  game.assign_attributes(
    started_at: solved_at - duration_seconds.seconds,
    solved_at: solved_at,
    attempts_count: attempts_count.clamp(1, Game::MAX_ATTEMPTS),
    hints_used: hints_used.clamp(0, Game::MAX_HINTS),
    points: computed_points,
    daily: daily
  )
  game.save!
end

ensure_surrendered_demo_game = lambda do |player:, cryptic:, gave_up_at:, duration_seconds: 140, hints_used: 2, attempts_count: 3|
  return if cryptic.nil?

  game = Game.find_or_initialize_by(player: player, cryptic: cryptic)
  return unless game.new_record?

  game.assign_attributes(
    started_at: gave_up_at - duration_seconds.seconds,
    gave_up_at: gave_up_at,
    attempts_count: attempts_count.clamp(0, Game::MAX_ATTEMPTS),
    hints_used: hints_used.clamp(0, Game::MAX_HINTS),
    points: 0,
    daily: false
  )
  game.save!
end

# Jugador bloqueado de demostración (verifica que se mantiene aunque ya esté en BlockedName)
blocked_demo = Player.matching_name_ci("TrolleoSpam").first || begin
  BlockedName.matching_ci("TrolleoSpam").delete_all
  Player.create!(name: "TrolleoSpam")
end

# Jugador activo recién registrado sin crípticos resueltos
novato_demo = find_or_create_demo_player.call("RecienLlegado")

active_cryptics = Cryptic.active.order(:source_id).to_a

if active_cryptics.any?
  zone = Time.find_zone!("America/Argentina/Buenos_Aires")
  now = Time.current.in_time_zone(zone)
  today_solve_base = [ now - 10.minutes, now.beginning_of_day + 5.minutes ].max
  today_solve_base = now if today_solve_base > now

  day_timestamp = lambda do |days_ago, minute_offset = 0|
    if days_ago.zero?
      [ today_solve_base - minute_offset.minutes, now.beginning_of_day + 1.minute ].max
    else
      (now - days_ago.days).change(hour: 15, min: (10 + minute_offset) % 60, sec: 0)
    end
  end

  faciles   = active_cryptics.select(&:facil?)
  medios    = active_cryptics.select(&:medio?)
  avanzados = active_cryptics.select(&:avanzado?)
  pool_for  = ->(list) { list.presence || active_cryptics }

  # 1. Valentina: 11 días consecutivos hasta hoy -> Insignia Rubí (10+ días, factor 1,50x)
  valentina = find_or_create_demo_player.call("Valentina")
  11.times do |idx|
    days_ago = 10 - idx
    cryptic = active_cryptics[idx % active_cryptics.size]
    streak_day = idx + 1
    duration = 48 + (idx * 6)
    hints = idx % 4 == 3 ? 1 : 0
    is_daily = days_ago.zero?
    pts = ScoreCalculator.calcular(cryptic, cryptic.difficulty, duration, hints, streak_day, daily: is_daily)

    ensure_solved_demo_game.call(
      player: valentina,
      cryptic: cryptic,
      solved_at: day_timestamp.call(days_ago, idx),
      duration_seconds: duration,
      hints_used: hints,
      attempts_count: 1 + (idx % 2),
      points: pts,
      daily: is_daily
    )
  end

  # 2 y 3. Santino y Camila_G1: empate exacto en puntos (600 pts), desempata Santino por menor tiempo promedio (42s vs 115s)
  santino = find_or_create_demo_player.call("Santino")
  camila  = find_or_create_demo_player.call("Camila_G1")
  2.times do |idx|
    cryptic = pool_for.call(avanzados)[idx % pool_for.call(avanzados).size]
    ensure_solved_demo_game.call(
      player: santino,
      cryptic: cryptic,
      solved_at: day_timestamp.call(idx, 2),
      duration_seconds: 42,
      hints_used: 0,
      points: 300
    )
    ensure_solved_demo_game.call(
      player: camila,
      cryptic: cryptic,
      solved_at: day_timestamp.call(idx, 4),
      duration_seconds: 115,
      hints_used: 0,
      points: 300
    )
  end

  # 4. Mateo_LP: 5 días seguidos activos -> Insignia Oro
  mateo = find_or_create_demo_player.call("Mateo_LP")
  5.times do |idx|
    days_ago = 4 - idx
    cryptic = pool_for.call(medios)[idx % pool_for.call(medios).size]
    ensure_solved_demo_game.call(
      player: mateo,
      cryptic: cryptic,
      solved_at: day_timestamp.call(days_ago, 6),
      duration_seconds: 75 + (idx * 8),
      hints_used: idx.zero? ? 1 : 0,
      points: 210
    )
  end

  # 5. Martin_99: racha histórica de 5 días hace más de una semana, pero racha actual en 0 (muestra diferencia Histórico vs Esta semana)
  martin = find_or_create_demo_player.call("Martin_99")
  5.times do |idx|
    days_ago = 12 - idx
    cryptic = active_cryptics[(idx + 5) % active_cryptics.size]
    ensure_solved_demo_game.call(
      player: martin,
      cryptic: cryptic,
      solved_at: day_timestamp.call(days_ago, 8),
      duration_seconds: 68,
      hints_used: 0,
      points: 190
    )
  end

  # 6 a 22. Resto de competidores activos para completar los 22 puestos (Top 20 lleno + puestos #21 y #22 fuera del Top 20)
  competidores_demo = [
    { name: "Lucia_Sur",   days: [ 2, 1, 0 ], pool: medios,    points: 185, duration: 64,  hints: 0 },
    { name: "Tomas_R",     days: [ 1, 0 ],    pool: avanzados, points: 260, duration: 92,  hints: 1 },
    { name: "Sofia_BA",    days: [ 2, 1, 0 ], pool: faciles,   points: 150, duration: 38,  hints: 0 },
    { name: "Joaquin_7",   days: [ 1, 0 ],    pool: medios,    points: 215, duration: 80,  hints: 0 },
    { name: "Micaela",     days: [ 0 ],       pool: avanzados, points: 390, duration: 110, hints: 0 },
    { name: "Bautista",    days: [ 1, 0 ],    pool: medios,    points: 185, duration: 95,  hints: 1 },
    { name: "Julieta_M",   days: [ 0 ],       pool: avanzados, points: 340, duration: 125, hints: 1 },
    { name: "Agustin_LP",  days: [ 3, 2 ],    pool: medios,    points: 165, duration: 72,  hints: 0 },
    { name: "Renata",      days: [ 1, 0 ],    pool: faciles,   points: 155, duration: 44,  hints: 0 },
    { name: "Lautaro_2",   days: [ 0 ],       pool: medios,    points: 295, duration: 88,  hints: 0 },
    { name: "Catalina",    days: [ 0 ],       pool: medios,    points: 270, duration: 102, hints: 1 },
    { name: "Franco_UNLP", days: [ 1, 0 ],    pool: faciles,   points: 125, duration: 51,  hints: 0 },
    { name: "Morena",      days: [ 0 ],       pool: medios,    points: 230, duration: 118, hints: 2 },
    { name: "Nicolas_R",   days: [ 4 ],       pool: medios,    points: 210, duration: 90,  hints: 1 },
    { name: "Delfina",     days: [ 0 ],       pool: faciles,   points: 180, duration: 55,  hints: 0 },
    { name: "Ignacio_9",   days: [ 0 ],       pool: faciles,   points: 140, duration: 66,  hints: 1 },
    { name: "Paula_Sur",   days: [ 0 ],       pool: faciles,   points: 95,  duration: 78,  hints: 2 }
  ]

  competidores_demo.each_with_index do |cfg, c_idx|
    player = find_or_create_demo_player.call(cfg[:name])
    chosen_pool = pool_for.call(cfg[:pool]).rotate(c_idx)

    cfg[:days].uniq.each_with_index do |days_ago, g_idx|
      cryptic = chosen_pool[g_idx % chosen_pool.size]
      next if cryptic.nil?

      ensure_solved_demo_game.call(
        player: player,
        cryptic: cryptic,
        solved_at: day_timestamp.call(days_ago, c_idx + g_idx),
        duration_seconds: cfg[:duration] + (g_idx * 5),
        hints_used: (cfg[:hints] + g_idx).clamp(0, Game::MAX_HINTS),
        attempts_count: 1 + (g_idx % 3),
        points: cfg[:points]
      )
    end
  end

  # Partida previa para el jugador bloqueado (demuestra que sus puntos no figuran en el ranking público)
  ensure_solved_demo_game.call(
    player: blocked_demo,
    cryptic: active_cryptics.first,
    solved_at: day_timestamp.call(1, 15),
    duration_seconds: 35,
    hints_used: 0,
    points: 950
  )

  # Partidas rendidas para nutrir gráficos de estadísticas administrativas
  ensure_surrendered_demo_game.call(
    player: novato_demo,
    cryptic: active_cryptics.last,
    gave_up_at: day_timestamp.call(0, 3),
    hints_used: 3,
    attempts_count: Game::MAX_ATTEMPTS
  )
  ensure_surrendered_demo_game.call(
    player: mateo,
    cryptic: active_cryptics.last,
    gave_up_at: day_timestamp.call(2, 12),
    hints_used: 4,
    attempts_count: 4
  )
else
  puts "  aviso: no hay crípticos activos para sembrar partidas de demostración."
end

blocked_demo.block! unless blocked_demo.blocked?
puts "Jugadores de demostración listos: #{Player.active.count} activos, #{Player.blocked.count} bloqueados (#{Game.count} partidas)."
