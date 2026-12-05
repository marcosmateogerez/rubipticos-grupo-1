require "test_helper"

class StreaksControllerTest < ActionDispatch::IntegrationTest
  setup do
    @cryptic_seq = 0
    Game.delete_all
    Player.delete_all
    BlockedName.delete_all
    Cryptic.delete_all
    GameSetting.delete_all
  end

  test "Redirige a elegir nombre con return_to cuando no hay jugador activo" do
    get racha_path

    assert_redirected_to new_player_path(return_to: racha_path)
    assert_equal "Elegí un nombre de jugador para ver tu racha e historial.", flash[:alert]
  end

  test "Muestra estado vacío y factor 1,00x cuando el jugador aún no tiene partidas" do
    player = Player.create!(name: "NuevoJugador")
    play_as(player)

    get racha_path

    assert_response :success
    assert_select "h1", /Mi racha e historial/
    assert_select ".font-monospace", text: "1,00x"
    assert_select "h3", text: /Todavía no jugaste ninguna partida/
  end

  test "Muestra KPIs de racha, críptico diario, compartir WhatsApp e historial sin filtrar el tipo en curso" do
    player = Player.create!(name: "Pedrito")
    play_as(player)

    now = Time.current
    # Racha de 2 días (ayer y hoy) -> factor 1,10x e insignia Plata
    Game.create!(
      player: player,
      cryptic: create_cryptic!(difficulty: "facil", kind: "charada"),
      started_at: (now - 1.day) - 50.seconds,
      solved_at: now - 1.day,
      attempts_count: 1,
      hints_used: 0,
      points: 105
    )
    solved_daily = Game.create!(
      player: player,
      cryptic: create_cryptic!(difficulty: "avanzado", kind: "charada"),
      started_at: now - 130.seconds,
      solved_at: now - 10.seconds,
      attempts_count: 2,
      hints_used: 1,
      points: 528,
      daily: true
    )
    # Partida en curso con 0 pistas: no debe revelar el tipo "Charada"
    Game.create!(
      player: player,
      cryptic: create_cryptic!(difficulty: "medio", kind: "charada"),
      started_at: now - 5.seconds,
      attempts_count: 0,
      hints_used: 0,
      points: 0
    )

    get racha_path

    assert_response :success
    assert_select ".font-monospace", text: "1,10x"
    assert_select ".streak-badge", text: /Plata/
    assert_select ".streak-day-cell", count: 14
    assert_select "tbody tr", count: 3
    assert_select "tbody .badge", text: "Del día"
    assert_select "tbody td", text: /Oculto \(en curso\)/, count: 1
    assert_select "tbody td", text: /Charada/, count: 2
    assert_select "tbody td", text: /2m 0s/
    assert_select "tbody td", text: /\+528/
    assert_select "a[href=?]", partidas_compartir_path(game_id: solved_daily.id)
  end

  private

    def create_cryptic!(difficulty: "facil", kind: "charada")
      @cryptic_seq += 1
      Cryptic.create!(
        source_id: "test-ctrl-streak-#{@cryptic_seq}",
        statement: "Sol y dado forman tropa",
        enumeration: "(7)",
        answer: "SOLDADO",
        definitions: [ "tropa" ],
        indicators: [ "y" ],
        material: [ "Sol", "dado" ],
        kind: kind,
        difficulty: difficulty,
        origin: "catedra",
        active: true
      )
    end
end
