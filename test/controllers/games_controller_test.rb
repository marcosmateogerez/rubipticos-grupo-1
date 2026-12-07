require "test_helper"

class GamesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @cryptic = Cryptic.create!(
      source_id: "test-1", statement: "La cama tejida esconde la infusión argentina",
      enumeration: "(4)", answer: "MATE", definitions: [ "la infusión argentina" ],
      indicators: [ "esconde" ], material: [ "cama tejida" ],
      kind: "oculta", difficulty: "facil"
    )
    post player_path, params: { player: { name: "Ana" } } # deja la cookie del jugador
  end

  test "elegir la dificultad asigna el críptico sin arrancar el reloj" do
    post partidas_path, params: { difficulty: "facil" }

    game = Game.last
    assert_nil game.started_at
    assert_includes response.body, "Tu críptico está listo"
    assert_not_includes response.body, @cryptic.statement
  end

  test "tocar Jugar arranca el reloj y muestra el críptico" do
    post partidas_path, params: { difficulty: "facil" }
    game = Game.last

    post partidas_jugar_path, params: { game_id: game.id }

    assert game.reload.started?
    assert_includes response.body, @cryptic.statement
  end

  test "no se puede responder sin tocar Jugar" do
    post partidas_path, params: { difficulty: "facil" }
    game = Game.last

    post partidas_intento_path, params: { game_id: game.id, answer: "MATE" }

    assert_redirected_to partidas_path
    assert_nil game.reload.solved_at
  end
  test "si no quedan crípticos de esa dificultad, avisa sin crear partida" do
    post partidas_path, params: { difficulty: "avanzado" }

    assert_response :unprocessable_content
    assert_includes response.body, "No hay crípticos disponibles"
    assert_equal 0, Game.count
  end
  test "no se puede pedir una pista sin tocar Jugar" do
    post partidas_path, params: { difficulty: "facil" }
    game = Game.last

    post partidas_pista_path, params: { game_id: game.id }

    assert_redirected_to partidas_path
    assert_equal 0, game.reload.hints_used
  end
end
