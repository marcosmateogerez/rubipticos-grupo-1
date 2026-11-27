require "test_helper"

class LeaderboardQueryTest < ActiveSupport::TestCase
  setup do
    @zone = Time.find_zone!("America/Argentina/Buenos_Aires")
    # Miércoles al mediodía en hora de Argentina para tener margen dentro de la misma semana
    @now = @zone.local(2026, 11, 25, 12, 0, 0)
    @cryptic_seq = 0

    Game.delete_all
    Player.delete_all
    BlockedName.delete_all
    Cryptic.delete_all
    GameSetting.delete_all
  end

  test "Ordena por puntos descendente y desempata por menor tiempo promedio" do
    ana = Player.create!(name: "Ana")
    beto = Player.create!(name: "Beto")
    caro = Player.create!(name: "Caro")

    create_solved_game!(player: ana, points: 300, duration_seconds: 90, solved_at: @now - 1.hour)
    create_solved_game!(player: beto, points: 300, duration_seconds: 50, solved_at: @now - 1.hour)
    create_solved_game!(player: caro, points: 450, duration_seconds: 180, solved_at: @now - 1.hour)

    entries = LeaderboardQuery.new(tab: "historico", reference_time: @now).top_entries

    assert_equal [ "Caro", "Beto", "Ana" ], entries.map(&:name)
    assert_equal [ 1, 2, 3 ], entries.map(&:position)
  end

  test "Calcula métricas de columnas requeridas e insignia de racha más alta" do
    pedrito = Player.create!(name: "Pedrito")

    # Racha histórica de 4 días hace dos semanas (insignia Oro) y racha activa de 2 días (ayer y hoy)
    4.times do |offset|
      day = @now - (14 - offset).days
      create_solved_game!(player: pedrito, points: 100, duration_seconds: 60, hints_used: 0, solved_at: day)
    end
    create_solved_game!(player: pedrito, points: 150, duration_seconds: 84, hints_used: 0, solved_at: @now - 1.day)
    create_solved_game!(player: pedrito, points: 250, duration_seconds: 132, hints_used: 2, solved_at: @now - 2.hours)

    entry = LeaderboardQuery.new(tab: "semana", reference_time: @now).top_entries.first

    assert_equal 1, entry.position
    assert_equal "Pedrito", entry.name
    assert_equal 400, entry.points
    assert_equal 2, entry.solved_count
    assert_in_delta 108.0, entry.avg_time_seconds, 0.01
    assert_equal "1m 48s", entry.formatted_avg_time
    assert_equal 50.0, entry.no_hints_percentage
    assert_equal 2, entry.current_streak
    assert_equal 4, entry.best_streak
    assert_equal "oro", entry.highest_badge[:key]
    assert_equal "Oro", entry.highest_badge[:name]
  end

  test "Excluye jugadores bloqueados e ignora partidas rendidas o en curso" do
    activo = Player.create!(name: "Activo")
    bloqueado = Player.create!(name: "Ofensivo")
    sin_resolver = Player.create!(name: "Abandono")

    create_solved_game!(player: activo, points: 120, duration_seconds: 45, solved_at: @now - 1.hour)
    create_solved_game!(player: bloqueado, points: 900, duration_seconds: 20, solved_at: @now - 1.hour)
    bloqueado.block!

    # Partida rendida y partida en curso
    Game.create!(
      player: sin_resolver,
      cryptic: create_cryptic!,
      started_at: @now - 10.minutes,
      gave_up_at: @now - 5.minutes,
      points: 0
    )
    Game.create!(
      player: activo,
      cryptic: create_cryptic!,
      started_at: @now - 3.minutes,
      points: 0
    )

    query = LeaderboardQuery.new(tab: "historico", current_player: bloqueado, reference_time: @now)
    entries = query.top_entries

    assert_equal [ "Activo" ], entries.map(&:name)
    assert_equal 1, entries.first.solved_count
    assert_equal "45s", entries.first.formatted_avg_time
    assert_nil query.current_player_entry
  end

  test "Filtra Esta semana desde el lunes a las 00:00 en hora de Argentina" do
    lunes_inicio = @now.beginning_of_week(:monday)
    domingo_noche = lunes_inicio - 10.minutes

    semanal = Player.create!(name: "Semanal")
    anterior = Player.create!(name: "SemanaPasada")

    create_solved_game!(player: semanal, points: 180, duration_seconds: 60, solved_at: lunes_inicio + 5.minutes)
    create_solved_game!(player: anterior, points: 500, duration_seconds: 30, solved_at: domingo_noche)

    semana_entries = LeaderboardQuery.new(tab: "semana", reference_time: @now).top_entries
    historico_entries = LeaderboardQuery.new(tab: "historico", reference_time: @now).top_entries

    assert_equal [ "Semanal" ], semana_entries.map(&:name)
    assert_equal [ "SemanaPasada", "Semanal" ], historico_entries.map(&:name)
  end

  test "Filtra por dificultad en pestañas de puntos y lo ignora en Mejores rachas" do
    lucia = Player.create!(name: "Lucia")
    marcos = Player.create!(name: "Marcos")

    create_solved_game!(player: lucia, difficulty: "avanzado", points: 300, duration_seconds: 100, solved_at: @now - 1.hour)
    create_solved_game!(player: marcos, difficulty: "facil", points: 100, duration_seconds: 40, solved_at: @now - 1.day)
    create_solved_game!(player: marcos, difficulty: "facil", points: 100, duration_seconds: 40, solved_at: @now - 1.hour)

    avanzado_entries = LeaderboardQuery.new(tab: "Histórico", difficulty: "AVANZADO", reference_time: @now).top_entries
    assert_equal [ "Lucia" ], avanzado_entries.map(&:name)

    rachas_query = LeaderboardQuery.new(tab: "rachas", difficulty: "avanzado", reference_time: @now)
    assert_equal "todas", rachas_query.difficulty
    assert_equal [ "Marcos", "Lucia" ], rachas_query.top_entries.map(&:name)
    assert_equal [ 2, 1 ], rachas_query.top_entries.map(&:current_streak)
  end

  test "Reinicia la racha actual a cero si se saltea un día pero mantiene la mejor racha" do
    jugador = Player.create!(name: "Constante")

    # Jugó hace 4, 3 y 2 días (3 seguidos), pero ayer y hoy no jugó
    create_solved_game!(player: jugador, points: 100, duration_seconds: 50, solved_at: @now - 4.days)
    create_solved_game!(player: jugador, points: 100, duration_seconds: 50, solved_at: @now - 3.days)
    create_solved_game!(player: jugador, points: 100, duration_seconds: 50, solved_at: @now - 2.days)

    entry = LeaderboardQuery.new(tab: "rachas", reference_time: @now).top_entries.first

    assert_equal 0, entry.current_streak
    assert_equal 3, entry.best_streak
    assert_equal "plata", entry.highest_badge[:key]
  end

  test "Calcula días de racha respetando la zona horaria de Argentina cerca de medianoche" do
    nocturno = Player.create!(name: "Nocturno")

    # Martes 23:30 ART (miércoles 02:30 UTC) y miércoles 22:30 ART (jueves 01:30 UTC) -> 2 días consecutivos en ART
    martes_noche = @zone.local(2026, 11, 24, 23, 30, 0)
    miercoles_noche = @zone.local(2026, 11, 25, 22, 30, 0)
    referencia = @zone.local(2026, 11, 25, 23, 0, 0)

    create_solved_game!(player: nocturno, points: 100, duration_seconds: 60, solved_at: martes_noche)
    create_solved_game!(player: nocturno, points: 100, duration_seconds: 60, solved_at: miercoles_noche)

    entry = LeaderboardQuery.new(tab: "rachas", reference_time: referencia).top_entries.first

    assert_equal 2, entry.current_streak
    assert_equal 2, entry.best_streak
  end

  test "Respeta leaderboard_reset_at ignorando partidas previas al reinicio" do
    viejo = Player.create!(name: "Historico")
    nuevo = Player.create!(name: "PostReset")

    reset_time = @now - 2.hours
    GameSetting.current.update!(leaderboard_reset_at: reset_time)

    create_solved_game!(player: viejo, points: 800, duration_seconds: 30, solved_at: reset_time - 5.minutes)
    create_solved_game!(player: nuevo, points: 150, duration_seconds: 60, solved_at: reset_time + 5.minutes)

    entries = LeaderboardQuery.new(tab: "historico", reference_time: @now).top_entries

    assert_equal [ "PostReset" ], entries.map(&:name)
    assert_equal 150, entries.first.points
  end

  test "Limita al Top 20 e identifica al jugador actual fuera del Top 20 con su posición real" do
    22.times do |i|
      player = Player.create!(name: format("Jugador_%02d", i + 1))
      create_solved_game!(player: player, points: 1000 - (i * 10), duration_seconds: 60, solved_at: @now - 1.hour)
    end

    jugador_22 = Player.find_by!(name: "Jugador_22")
    jugador_05 = Player.find_by!(name: "Jugador_05")

    outside_query = LeaderboardQuery.new(tab: "historico", current_player: jugador_22, reference_time: @now)
    assert_equal 20, outside_query.top_entries.size
    assert outside_query.current_player_outside_top?
    assert_equal 22, outside_query.current_player_entry.position
    assert_equal "Jugador_22", outside_query.current_player_entry.name

    inside_query = LeaderboardQuery.new(tab: "historico", current_player: jugador_05, reference_time: @now)
    assert_not inside_query.current_player_outside_top?
    assert_equal 5, inside_query.current_player_entry.position
    assert inside_query.top_entries[4].current_player?
  end

  test "Permite configurar umbrales personalizados de insignias" do
    custom_tiers = [
      { key: "maestro", name: "Maestro", min_days: 5 },
      { key: "iniciado", name: "Iniciado", min_days: 2 }
    ]

    assert_nil LeaderboardQuery.badge_for(1, tiers: custom_tiers)
    assert_equal "iniciado", LeaderboardQuery.badge_for(3, tiers: custom_tiers)[:key]
    assert_equal "maestro", LeaderboardQuery.badge_for(10, tiers: custom_tiers)[:key]
    assert_equal "rubi", LeaderboardQuery.badge_for(12)[:key]
  end

  private

    def create_cryptic!(difficulty: "facil")
      @cryptic_seq += 1
      Cryptic.create!(
        source_id: "test-lb-#{@cryptic_seq}",
        statement: "Sol y dado forman tropa",
        enumeration: "(7)",
        answer: "SOLDADO",
        definitions: [ "tropa" ],
        indicators: [ "y" ],
        material: [ "Sol", "dado" ],
        kind: "charada",
        difficulty: difficulty,
        origin: "catedra",
        active: true
      )
    end

    def create_solved_game!(player:, points:, duration_seconds:, solved_at:, difficulty: "facil", hints_used: 0)
      Game.create!(
        player: player,
        cryptic: create_cryptic!(difficulty: difficulty),
        started_at: solved_at - duration_seconds.seconds,
        solved_at: solved_at,
        attempts_count: 1,
        hints_used: hints_used,
        points: points
      )
    end
end
