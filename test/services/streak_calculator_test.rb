require "test_helper"

class StreakCalculatorTest < ActiveSupport::TestCase
  setup do
    @zone = Time.find_zone!("America/Argentina/Buenos_Aires")
    @now = @zone.local(2026, 12, 5, 15, 0, 0)
    @cryptic_seq = 0

    Game.delete_all
    Player.delete_all
    Cryptic.delete_all
  end

  test "Devuelve racha actual y mejor en cero cuando el jugador no tiene partidas resueltas" do
    player = Player.create!(name: "SinPartidas")

    assert_equal({ actual: 0, mejor: 0 }, StreakCalculator.calcular(player))
  end

  test "Mantiene la racha activa si resolvió hoy o ayer y agrupa múltiples aciertos del mismo día" do
    travel_to(@now) do
      hoy_player = Player.create!(name: "JugoHoy")
      ayer_player = Player.create!(name: "JugoAyer")

      create_solved_game!(player: hoy_player, solved_at: @now - 2.days)
      create_solved_game!(player: hoy_player, solved_at: @now - 1.day)
      create_solved_game!(player: hoy_player, solved_at: @now - 3.hours)
      create_solved_game!(player: hoy_player, solved_at: @now - 1.hour)

      create_solved_game!(player: ayer_player, solved_at: @now - 2.days)
      create_solved_game!(player: ayer_player, solved_at: @now - 1.day)

      assert_equal({ actual: 3, mejor: 3 }, StreakCalculator.calcular(hoy_player))
      assert_equal({ actual: 2, mejor: 2 }, StreakCalculator.calcular(ayer_player))
    end
  end

  test "Reinicia la racha actual a cero cuando pasa al menos un día completo sin jugar pero conserva la mejor racha" do
    travel_to(@now) do
      player = Player.create!(name: "Inactivo")

      create_solved_game!(player: player, solved_at: @now - 5.days)
      create_solved_game!(player: player, solved_at: @now - 4.days)
      create_solved_game!(player: player, solved_at: @now - 3.days)

      assert_equal({ actual: 0, mejor: 3 }, StreakCalculator.calcular(player))
    end
  end

  test "Calcula rachas en lote respetando el filtro since cuando se indica" do
    travel_to(@now) do
      ana = Player.create!(name: "Ana")
      beto = Player.create!(name: "Beto")

      create_solved_game!(player: ana, solved_at: @now - 2.days)
      create_solved_game!(player: ana, solved_at: @now - 1.day)
      create_solved_game!(player: beto, solved_at: @now - 4.days)

      result_all = StreakCalculator.calcular_para_jugadores([ ana.id, beto.id ])
      assert_equal({ actual: 2, mejor: 2 }, result_all[ana.id])
      assert_equal({ actual: 0, mejor: 1 }, result_all[beto.id])

      result_since = StreakCalculator.calcular_para_jugadores([ ana.id, beto.id ], since: @now - 30.hours)
      assert_equal({ actual: 1, mejor: 1 }, result_since[ana.id])
      assert_equal({ actual: 0, mejor: 0 }, result_since[beto.id])
    end
  end

  private

    def create_cryptic!
      @cryptic_seq += 1
      Cryptic.create!(
        source_id: "test-sc-#{@cryptic_seq}",
        statement: "Sol y dado forman tropa",
        enumeration: "(7)",
        answer: "SOLDADO",
        definitions: [ "tropa" ],
        indicators: [ "y" ],
        material: [ "Sol", "dado" ],
        kind: "charada",
        difficulty: "facil",
        origin: "catedra",
        active: true
      )
    end

    def create_solved_game!(player:, solved_at:)
      Game.create!(
        player: player,
        cryptic: create_cryptic!,
        started_at: solved_at - 45.seconds,
        solved_at: solved_at,
        attempts_count: 1,
        hints_used: 0,
        points: 100
      )
    end
end
