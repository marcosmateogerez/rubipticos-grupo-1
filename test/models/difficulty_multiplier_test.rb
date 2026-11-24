require "test_helper"

class DifficultyMultiplierTest < ActiveSupport::TestCase
  test "acepta valores mayores a 0 y hasta 5, con decimales" do
    assert DifficultyMultiplier.new(difficulty: "avanzado", multiplier: 2.5).valid?
    assert DifficultyMultiplier.new(difficulty: "avanzado", multiplier: 5).valid?
  end

  test "rechaza 0 y valores mayores a 5" do
    assert_not DifficultyMultiplier.new(difficulty: "avanzado", multiplier: 0).valid?
    assert_not DifficultyMultiplier.new(difficulty: "avanzado", multiplier: 5.01).valid?
  end

  test "rechaza una dificultad que no existe" do
    assert_not DifficultyMultiplier.new(difficulty: "imposible", multiplier: 1).valid?
  end

  test "rechaza una dificultad repetida" do
    assert_not DifficultyMultiplier.new(difficulty: "facil", multiplier: 1).valid?
  end

  test "la base rechaza un multiplicador fuera de rango aunque se saltee el modelo" do
    multiplier = difficulty_multipliers(:medio)
    assert_raises(ActiveRecord::StatementInvalid) { multiplier.update_column(:multiplier, 6) }
  end

  test "value_for devuelve el multiplicador de la dificultad" do
    assert_equal 2, DifficultyMultiplier.value_for("medio")
  end
end
