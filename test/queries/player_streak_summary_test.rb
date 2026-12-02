require "test_helper"

class PlayerStreakSummaryTest < ActiveSupport::TestCase
  setup do
    @zone = Time.find_zone!("America/Argentina/Buenos_Aires")
    @now = @zone.local(2026, 12, 2, 14, 0, 0)
    @cryptic_seq = 0

    Game.delete_all
    Player.delete_all
    BlockedName.delete_all
    Cryptic.delete_all
    GameSetting.delete_all
  end

  test "Devuelve valores iniciales en cero y factor 1,00x cuando el jugador no tiene partidas" do
    travel_to(@now) do
      player = Player.create!(name: "Inicial")

      summary = PlayerStreakSummary.new(player)

      assert_equal 0, summary.current_streak
      assert_equal 0, summary.best_streak
      assert_equal 1.0, summary.active_multiplier
      assert_equal "1,00x", summary.formatted_multiplier
      assert_not summary.solved_today?
      assert_nil summary.highest_badge
      assert_equal "bronce", summary.next_badge[:key]
      assert_equal 14, summary.recent_days.size
      assert_empty summary.games_history
    end
  end

  test "Delega en StreakCalculator y aplica tope de 1,50x e insignia Rubí con 10 o más días" do
    travel_to(@now) do
      player = Player.create!(name: "Constante")

      12.times do |offset|
        solved_time = @now - (11 - offset).days
        create_solved_game!(player: player, points: 150, solved_at: solved_time)
      end

      summary = PlayerStreakSummary.new(player)

      assert_equal 12, summary.current_streak
      assert_equal 12, summary.best_streak
      assert summary.solved_today?
      assert_equal 1.5, summary.active_multiplier
      assert_equal "1,50x", summary.formatted_multiplier
      assert_equal "rubi", summary.highest_badge[:key]
      assert_nil summary.next_badge
      assert_equal 1800, summary.total_points
    end
  end

  test "Reinicia la racha actual al saltear un día pero conserva mejor racha, insignia e historial tras reset del ranking" do
    travel_to(@now) do
      player = Player.create!(name: "Veterano")

      # 4 días seguidos la semana pasada (insignia Oro), pero sin jugar ayer ni hoy
      4.times do |offset|
        create_solved_game!(player: player, points: 100, solved_at: @now - (6 - offset).days)
      end

      # Aunque un admin reinicie el ranking, la racha e historial personal se preservan
      GameSetting.current.update!(leaderboard_reset_at: @now - 1.hour)

      summary = PlayerStreakSummary.new(player)

      assert_equal 0, summary.current_streak
      assert_equal "1,00x", summary.formatted_multiplier
      assert_equal 4, summary.best_streak
      assert_equal "oro", summary.highest_badge[:key]
      assert_equal "rubi", summary.next_badge[:key]
      assert_equal 6, summary.days_to_next_badge
      assert_equal 4, summary.total_solved
    end
  end

  test "Agrupa la actividad diaria respetando la medianoche en hora de Argentina" do
    martes_noche = @zone.local(2026, 12, 1, 23, 30, 0)
    miercoles_noche = @zone.local(2026, 12, 2, 22, 15, 0)
    referencia = @zone.local(2026, 12, 2, 23, 0, 0)

    travel_to(referencia) do
      player = Player.create!(name: "Nocturno")

      create_solved_game!(player: player, points: 120, solved_at: martes_noche)
      create_solved_game!(player: player, points: 180, solved_at: miercoles_noche)

      summary = PlayerStreakSummary.new(player)

      assert_equal 2, summary.current_streak
      assert_equal "1,10x", summary.formatted_multiplier
      assert summary.recent_days.last.today?
      assert_equal 1, summary.recent_days.last.solved_count
      assert_equal 180, summary.recent_days.last.points
    end
  end

  private

    def create_cryptic!(difficulty: "medio")
      @cryptic_seq += 1
      Cryptic.create!(
        source_id: "test-streak-#{@cryptic_seq}",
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

    def create_solved_game!(player:, points:, solved_at:, difficulty: "medio", duration_seconds: 90, hints_used: 0)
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
