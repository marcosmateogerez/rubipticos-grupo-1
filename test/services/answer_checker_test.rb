require "test_helper"

class AnswerCheckerTest < ActiveSupport::TestCase
  setup do
    @player = Player.create!(name: "Tester")
    @cryptic = Cryptic.create!(
      source_id: "t-mate", statement: "La cama tejida esconde la infusión argentina",
      enumeration: "(4)", answer: "MATE", kind: "oculta", difficulty: "facil",
      definitions: [ "la infusión argentina" ], indicators: [ "esconde" ], material: [ "cama tejida" ]
    )
    @game = @player.games.create!(cryptic: @cryptic, started_at: 30.seconds.ago)
  end

  test "Acierta con la respuesta normalizada y guarda la partida resuelta con su puntaje" do
    result = AnswerChecker.call(@game, " mate. ")

    assert_equal :solved, result.status
    assert @game.reload.resuelta?
    assert_equal 210, @game.points
    assert_equal 210, result.points
  end

  test "Una respuesta incorrecta suma un intento y la partida sigue" do
    result = AnswerChecker.call(@game, "TORO")

    assert_equal :wrong, result.status
    assert_equal 1, @game.reload.attempts_count
    assert @game.en_curso?
  end

  test "Al quinto intento incorrecto la partida se da por perdida con 0 puntos" do
    @game.update!(attempts_count: Game::MAX_ATTEMPTS - 1)

    result = AnswerChecker.call(@game, "TORO")

    assert_equal :out_of_attempts, result.status
    assert @game.reload.rendida?
    assert_equal 0, @game.points
  end

  test "La Ñ no se confunde con la N" do
    @cryptic.update_columns(answer: "CAÑA")

    assert_equal :wrong, AnswerChecker.call(@game, "CANA").status
  end
end
