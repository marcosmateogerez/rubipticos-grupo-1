require "test_helper"

class Admin::PlayersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @cryptic_seq = 0
    Game.delete_all
    Player.delete_all
    BlockedName.delete_all
    Cryptic.delete_all
    GameSetting.delete_all
  end

  test "Sin sesión redirige al inicio de sesión de administración" do
    player = Player.create!(name: "Pedrito")

    get admin_players_path
    assert_redirected_to new_session_path

    patch block_admin_player_path(player)
    assert_redirected_to new_session_path

    post reset_leaderboard_admin_players_path
    assert_redirected_to new_session_path
  end

  test "Rechaza con 403 Forbidden al rol editor de puntajes en todas las acciones" do
    player = Player.create!(name: "Pedrito")
    sign_in_as users(:editor)

    get admin_players_path
    assert_response :forbidden

    patch block_admin_player_path(player)
    assert_response :forbidden
    assert_not player.reload.blocked?

    patch unblock_admin_player_path(player)
    assert_response :forbidden

    post reset_leaderboard_admin_players_path
    assert_response :forbidden
    assert_nil GameSetting.find_by(id: 1)&.leaderboard_reset_at
  end

  test "Muestra el enlace Jugadores en el menú al admin y lo oculta al editor de puntajes" do
    sign_in_as users(:editor)
    get admin_root_path
    assert_response :success
    assert_select "a[href=?]", admin_players_path, count: 0

    sign_out
    sign_in_as users(:admin)
    get admin_root_path
    assert_response :success
    assert_select "a[href=?]", admin_players_path
  end

  test "Permite al administrador listar jugadores con su puntaje, racha y estado" do
    ana = Player.create!(name: "Ana")
    create_solved_game!(player: ana, points: 240, solved_at: 1.day.ago)
    create_solved_game!(player: ana, points: 160, solved_at: 10.minutes.ago)

    sign_in_as users(:admin)
    get admin_players_path

    assert_response :success
    assert_select "h1", /Gestión de jugadores/
    assert_select "tr##{dom_id(ana)}" do
      assert_select "td", text: /Ana/
      assert_select "td", text: /Activo/
      assert_select "td", text: /400/
      assert_select "td", text: /2 días/
    end
  end

  test "Bloquear un jugador lo oculta del ranking y registra su nombre en BlockedName" do
    ofensivo = Player.create!(name: "MalNombre")
    create_solved_game!(player: ofensivo, points: 500, solved_at: 10.minutes.ago)

    sign_in_as users(:admin)
    patch block_admin_player_path(ofensivo)

    assert_redirected_to admin_players_path
    assert_response :see_other
    assert_match(/\ASe bloqueó al jugador/, flash[:notice])
    assert ofensivo.reload.blocked?
    assert BlockedName.blocked?("malnombre")

    # Ya no aparece en la tabla de posiciones pública ni se puede volver a registrar
    get posiciones_path(tab: "historico")
    assert_select "td", text: /MalNombre/, count: 0
    assert_not Player.new(name: "MalNombre").valid?
  end

  test "Desbloquear un jugador lo rehabilita y quita el nombre de BlockedName" do
    jugador = Player.create!(name: "Rehabilitado")
    jugador.block!

    sign_in_as users(:admin)
    patch unblock_admin_player_path(jugador)

    assert_redirected_to admin_players_path
    assert_response :see_other
    assert_match(/\ASe rehabilitó al jugador/, flash[:notice])
    assert_not jugador.reload.blocked?
    assert_not BlockedName.blocked?("rehabilitado")
  end

  test "Reiniciar la tabla de posiciones actualiza leaderboard_reset_at sin borrar partidas" do
    pedrito = Player.create!(name: "Pedrito")
    create_solved_game!(player: pedrito, points: 350, solved_at: 20.minutes.ago)

    sign_in_as users(:admin)

    assert_no_difference -> { Game.count } do
      post reset_leaderboard_admin_players_path
    end

    assert_redirected_to admin_players_path
    assert_response :see_other
    assert_match(/\ASe reinició la tabla de posiciones/, flash[:notice])
    assert_predicate GameSetting.current.leaderboard_reset_at, :present?

    # El ranking público queda limpio mientras el historial del jugador permanece en la base
    get posiciones_path(tab: "historico")
    assert_select "tbody tr", count: 0
    assert_equal 1, pedrito.games.resueltas.count
  end

  private

    def create_cryptic!
      @cryptic_seq += 1
      Cryptic.create!(
        source_id: "test-admin-ctrl-#{@cryptic_seq}",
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
