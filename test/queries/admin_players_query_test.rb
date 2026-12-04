require "test_helper"

class AdminPlayersQueryTest < ActiveSupport::TestCase
  setup do
    @zone = Time.find_zone!("America/Argentina/Buenos_Aires")
    @now = @zone.local(2026, 12, 2, 15, 0, 0)
    @cryptic_seq = 0

    Game.delete_all
    Player.delete_all
    BlockedName.delete_all
    Cryptic.delete_all
    GameSetting.delete_all
  end

  test "Lista todos los jugadores incluyendo los que tienen cero partidas resueltas y los bloqueados" do
    travel_to(@now) do
      lider = Player.create!(name: "Lider")
      novato = Player.create!(name: "Novato")
      sancionado = Player.create!(name: "Sancionado")

      create_solved_game!(player: lider, points: 320, solved_at: @now - 1.day)
      create_solved_game!(player: lider, points: 180, solved_at: @now - 1.hour)
      create_solved_game!(player: sancionado, points: 150, solved_at: @now - 3.days)
      sancionado.block!

      # Partida en curso de Novato (no suma puntos ni resueltas)
      Game.create!(
        player: novato,
        cryptic: create_cryptic!,
        started_at: @now - 10.minutes,
        points: 0
      )

      query = AdminPlayersQuery.new
      rows = query.rows

      assert_equal [ "Lider", "Sancionado", "Novato" ], rows.map { |row| row.player.name }
      assert_equal [ 500, 150, 0 ], rows.map(&:points)
      assert_equal [ 2, 1, 0 ], rows.map(&:solved_count)
      assert_equal [ 2, 0, 0 ], rows.map(&:current_streak)
      assert_equal [ 2, 1, 0 ], rows.map(&:best_streak)
      assert_equal "plata", rows.first.highest_badge[:key]

      assert_equal({ total: 3, active: 2, blocked: 1, blocked_names: 1 }, query.counts)
    end
  end

  test "Filtra por estado activos o bloqueados y normaliza la entrada" do
    activo = Player.create!(name: "JugadoraOk")
    bloqueado = Player.create!(name: "JugadorBan")
    bloqueado.block!

    activos_rows = AdminPlayersQuery.new(status: "ACTIVOS").rows
    bloqueados_rows = AdminPlayersQuery.new(status: "Bloqueados").rows

    assert_equal [ activo.name ], activos_rows.map { |row| row.player.name }
    assert_equal [ bloqueado.name ], bloqueados_rows.map { |row| row.player.name }
  end

  test "Filtra por nombre sin distinguir mayúsculas y escapa comodines SQL" do
    pedro = Player.create!(name: "Pedro_1")
    Player.create!(name: "PedroX1")
    Player.create!(name: "Lucia")

    # El guion bajo debe tratarse como carácter literal y no como comodín de un carácter
    exact_underscore = AdminPlayersQuery.new(search: "PEDRO_1").rows
    assert_equal [ pedro.name ], exact_underscore.map { |row| row.player.name }
  end

  private

    def create_cryptic!(difficulty: "facil")
      @cryptic_seq += 1
      Cryptic.create!(
        source_id: "test-admin-q-#{@cryptic_seq}",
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

    def create_solved_game!(player:, points:, solved_at:)
      Game.create!(
        player: player,
        cryptic: create_cryptic!,
        started_at: solved_at - 60.seconds,
        solved_at: solved_at,
        attempts_count: 1,
        hints_used: 0,
        points: points
      )
    end
end
