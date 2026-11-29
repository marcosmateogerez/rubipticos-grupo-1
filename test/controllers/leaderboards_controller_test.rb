require "test_helper"

class LeaderboardsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @cryptic_seq = 0
    Game.delete_all
    Player.delete_all
    BlockedName.delete_all
    Cryptic.delete_all
    GameSetting.delete_all
  end

  test "Permite acceso público a la tabla de posiciones antes de elegir nombre" do
    ana = Player.create!(name: "Ana")
    create_solved_game!(player: ana, points: 240, duration_seconds: 84, hints_used: 0)

    get posiciones_path

    assert_response :success
    assert_select "h1", /Tabla de posiciones/
    assert_select "turbo-frame#leaderboard_content"
    assert_select "[role='tablist'] [role='tab'][aria-selected='true']", text: /Esta semana/
    assert_select "a", text: /Elegir nombre para competir/
    assert_select "tbody tr", count: 1
    assert_select "tbody td", text: /Ana/
    assert_select "tbody td", text: /1m 24s/
    assert_select "tbody td", text: /100%/
    assert_select "tbody td", text: /Bronce/
  end

  test "Permite cambiar entre pestañas y filtrar por dificultad solo en pestañas de puntos" do
    facil_player = Player.create!(name: "Facilista")
    avanzado_player = Player.create!(name: "Experta")

    create_solved_game!(player: facil_player, difficulty: "facil", points: 100, duration_seconds: 40, solved_at: 10.days.ago)
    create_solved_game!(player: avanzado_player, difficulty: "avanzado", points: 320, duration_seconds: 95, solved_at: 1.hour.ago)

    get posiciones_path(tab: "historico", difficulty: "avanzado")
    assert_response :success
    assert_select "[role='group'][aria-label='Filtrar por dificultad']"
    assert_select "tbody tr", count: 1
    assert_select "tbody td", text: /Experta/

    get posiciones_path(tab: "rachas")
    assert_response :success
    assert_select "[role='tab'][aria-selected='true']", text: /Mejores rachas/
    assert_select "[role='group'][aria-label='Filtrar por dificultad']", count: 0
    assert_select "tbody tr", count: 2
  end

  test "Muestra únicamente el Top 20 en la tabla principal y oculta jugadores bloqueados" do
    23.times do |index|
      player = Player.create!(name: format("Competidor_%02d", index + 1))
      create_solved_game!(player: player, points: 1000 - (index * 10), duration_seconds: 60)
    end

    bloqueado = Player.create!(name: "Sancionado")
    create_solved_game!(player: bloqueado, points: 5000, duration_seconds: 20)
    bloqueado.block!

    get posiciones_path(tab: "historico")

    assert_response :success
    assert_select "tbody tr", count: 20
    assert_select "td", text: /Sancionado/, count: 0
    assert_select "td", text: /Competidor_23/, count: 0
  end

  test "Resalta al jugador actual dentro del Top 20 sin duplicarlo al pie" do
    pedrito = Player.create!(name: "Pedrito")
    rival = Player.create!(name: "Rival")

    create_solved_game!(player: rival, points: 500, duration_seconds: 60)
    create_solved_game!(player: pedrito, points: 300, duration_seconds: 75)
    play_as(pedrito)

    get posiciones_path(tab: "historico")

    assert_response :success
    assert_select "tbody tr.leaderboard-row-current", count: 1 do
      assert_select "span", text: "Pedrito"
      assert_select ".badge", text: "Vos"
    end
    assert_select "tfoot", count: 0
  end

  test "Muestra al jugador actual al pie con su posición real cuando queda fuera del Top 20" do
    23.times do |index|
      player = Player.create!(name: format("Competidor_%02d", index + 1))
      create_solved_game!(player: player, points: 1000 - (index * 10), duration_seconds: 60)
    end

    jugador_23 = Player.find_by!(name: "Competidor_23")
    play_as(jugador_23)

    get posiciones_path(tab: "historico")

    assert_response :success
    assert_select "tbody tr", count: 20
    assert_select "tbody tr.leaderboard-row-current", count: 0
    assert_select "tfoot tr.leaderboard-row-current", count: 1 do
      assert_select "td", text: /#23/
      assert_select "span", text: "Competidor_23"
      assert_select ".badge", text: "Vos"
    end
  end

  test "No muestra fila al pie si el jugador actual está bloqueado" do
    visible = Player.create!(name: "Visible")
    bloqueado = Player.create!(name: "Sancionado")

    create_solved_game!(player: visible, points: 200, duration_seconds: 50)
    create_solved_game!(player: bloqueado, points: 900, duration_seconds: 30)
    bloqueado.block!
    play_as(bloqueado)

    get posiciones_path(tab: "historico")

    assert_response :success
    assert_select "td", text: /Sancionado/, count: 0
    assert_select "tfoot", count: 0
  end

  private

    def create_cryptic!(difficulty: "facil")
      @cryptic_seq += 1
      Cryptic.create!(
        source_id: "test-ctrl-lb-#{@cryptic_seq}",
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

    def create_solved_game!(player:, points:, duration_seconds:, difficulty: "facil", hints_used: 0, solved_at: Time.current)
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
