require "test_helper"

class PlayersControllerTest < ActionDispatch::IntegrationTest
  test "Permite acceder a elegir nombre sin sesión de administrador" do
    get new_player_path

    assert_response :success
    assert_select "h1", /Elegí tu nombre/
  end

  test "Crea un jugador válido y guarda su token en cookie firmada" do
    assert_difference -> { Player.count }, 1 do
      post player_path, params: { player: { name: "Pedrito" } }
    end

    assert_redirected_to root_path
    assert_equal "Bienvenido/a, Pedrito. Ya podés empezar a jugar.", flash[:notice]
    assert cookies[:player_token].present?

    player = Player.find_by!(name: "Pedrito")
    assert_not_equal player.token, cookies[:player_token], "La cookie debe ir firmada y no en texto plano"
  end

  test "Muestra sugerencia Pedrito_2 cuando el nombre ya está tomado" do
    Player.create!(name: "Pedrito")

    assert_no_difference -> { Player.count } do
      post player_path, params: { player: { name: "pedrito" } }
    end

    assert_response :unprocessable_entity
    assert_select "[data-name-suggestion-name-param='pedrito_2']"
  end

  test "Rechaza nombres con espacios en los extremos o fuera del largo permitido" do
    post player_path, params: { player: { name: " Pedrito" } }

    assert_response :unprocessable_entity
    assert_select "[role='alert']", /No puede tener espacios al principio ni al final/
  end

  test "Descarta una cookie adulterada y permite elegir un nombre nuevo" do
    cookies["player_token"] = "cookie-adulterada"

    get new_player_path
    assert_response :success

    assert_difference -> { Player.count }, 1 do
      post player_path, params: { player: { name: "NuevaCuenta" } }
    end

    assert_redirected_to root_path
  end

  test "Permite cambiar el nombre conservando el mismo jugador y token" do
    player = Player.create!(name: "Pedrito")
    original_id = player.id
    original_token = player.token
    play_as(player)

    patch player_path, params: { player: { name: "Pedro" } }

    assert_redirected_to edit_player_path
    assert_equal "Tu nombre se actualizó a Pedro. Se conservan tus puntos, historial y racha.", flash[:notice]

    player.reload
    assert_equal original_id, player.id
    assert_equal original_token, player.token
    assert_equal "Pedro", player.name
  end

  test "Permite cambiar mayúsculas del propio nombre sin conflicto de unicidad" do
    player = Player.create!(name: "pedrito")
    play_as(player)

    patch player_path, params: { player: { name: "Pedrito" } }

    assert_redirected_to edit_player_path
    assert_equal "Pedrito", player.reload.name
  end

  test "Sugiere variante disponible al intentar cambiar a un nombre tomado por otro jugador" do
    Player.create!(name: "Lucia")
    current = Player.create!(name: "Pedrito")
    play_as(current)

    patch player_path, params: { player: { name: "lucia" } }

    assert_response :unprocessable_entity
    assert_equal "Pedrito", current.reload.name
    assert_select "[data-name-suggestion-name-param='lucia_2']"
  end

  test "Impide cambiar el nombre si el jugador fue bloqueado" do
    player = Player.create!(name: "Ofensivo")
    player.block!
    play_as(player)

    patch player_path, params: { player: { name: "OtroNombre" } }

    assert_redirected_to edit_player_path
    assert_equal "Este jugador fue bloqueado por un administrador. Podés empezar como otro jugador.", flash[:alert]
    assert_equal "Ofensivo", player.reload.name
  end

  test "Empezar como otro jugador borra la cookie pero conserva al jugador en la base" do
    player = Player.create!(name: "Pedrito")
    play_as(player)

    assert_no_difference -> { Player.count } do
      delete reset_player_path
    end

    assert_redirected_to new_player_path
    assert_response :see_other
    assert_equal "Se cerró el acceso al jugador anterior. Elegí un nombre para empezar desde cero.", flash[:notice]
    assert_empty cookies[:player_token]
    assert Player.exists?(player.id)
  end

  test "Redirige a elegir nombre si intenta editar o reiniciar sin jugador activo" do
    get edit_player_path
    assert_redirected_to new_player_path
    assert_equal "Elegí un nombre antes de continuar.", flash[:alert]

    delete reset_player_path
    assert_redirected_to new_player_path
    assert_equal "Elegí un nombre antes de continuar.", flash[:alert]
  end

  test "Redirige a editar si ya existe un jugador activo al visitar nuevo" do
    player = Player.create!(name: "Pedrito")
    play_as(player)

    get new_player_path
    assert_redirected_to edit_player_path
    assert_equal "Ya tenés un jugador activo. Podés cambiar tu nombre o empezar como otro jugador.", flash[:notice]
  end

  test "Redirige a return_to local tras crear jugador e ignora URLs externas" do
    get new_player_path(return_to: "/posiciones")
    post player_path, params: { player: { name: "Valido1" } }
    assert_redirected_to "/posiciones"

    forget_player
    get new_player_path(return_to: "https://evil.example/phish")
    post player_path, params: { player: { name: "Valido2" } }
    assert_redirected_to root_path
  end
end
