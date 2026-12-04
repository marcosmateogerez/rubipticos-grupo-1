require "test_helper"

class CurrentPlayerTest < ActionDispatch::IntegrationTest
  setup do
    Game.delete_all
    Player.delete_all
  end

  test "Reanuda la identidad del jugador desde la cookie firmada en cualquier página pública" do
    player = Player.create!(name: "Pedrito")
    play_as(player)

    get root_path

    assert_response :success
    assert_select "nav button", text: /Pedrito/
  end

  test "Ignora una cookie sin firmar o con firma inválida sin lanzar errores" do
    player = Player.create!(name: "Pedrito")
    cookies["player_token"] = player.token

    get root_path

    assert_response :success
    assert_select "nav a", text: /Elegir nombre/
    assert_select "nav button", text: /Pedrito/, count: 0
  end

  test "Ignora una cookie firmada si el token ya no corresponde a ningún jugador en la base" do
    phantom = Player.create!(name: "Temporal")
    play_as(phantom)
    phantom.destroy!

    get root_path

    assert_response :success
    assert_select "nav a", text: /Elegir nombre/
  end

  test "Almacena únicamente player_token en la cookie sin guardar puntos ni rachas" do
    post player_path, params: { player: { name: "Segura" } }

    player = Player.find_by!(name: "Segura")
    raw_cookie = cookies["player_token"]

    assert_predicate raw_cookie, :present?
    assert_not_equal player.token, raw_cookie
    assert_nil cookies["points"]
    assert_nil cookies["streak"]
  end
end
