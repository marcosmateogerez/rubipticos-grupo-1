require "test_helper"

class ScoreCalculatorTest < ActiveSupport::TestCase
  setup do
    @anagrama = Cryptic.new(kind: "anagrama")
    @oculta = Cryptic.new(kind: "oculta")
  end

  test "ejemplo del enunciado: medio, 240 s, 1 pista y 4 días de racha da 144" do
    assert_equal 144, ScoreCalculator.calcular(@anagrama, "medio", 240, 1, 4)
  end

  test "usa los puntos por tipo configurados en el panel" do
      assert_equal 288, ScoreCalculator.calcular(@oculta, "medio", 240, 1, 4)
  end

  test "usa el multiplicador configurado para la dificultad" do
    difficulty_multipliers(:medio).update!(multiplier: 3)
    assert_equal 216, ScoreCalculator.calcular(@anagrama, "medio", 240, 1, 4)
  end
end
