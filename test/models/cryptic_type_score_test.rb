require "test_helper"

class CrypticTypeScoreTest < ActiveSupport::TestCase
  test "es válido con un tipo existente y puntos en rango" do
    assert CrypticTypeScore.new(kind: "charada", points: 100).valid?
  end

  test "rechaza puntos fuera del rango de 10 a 1000" do
    assert_not CrypticTypeScore.new(kind: "charada", points: 9).valid?
    assert_not CrypticTypeScore.new(kind: "charada", points: 1001).valid?
  end

  test "rechaza un tipo que no existe" do
    assert_not CrypticTypeScore.new(kind: "inventado", points: 100).valid?
  end

  test "rechaza un tipo repetido" do
    assert_not CrypticTypeScore.new(kind: "anagrama", points: 100).valid?
  end

  test "la base rechaza puntos fuera de rango aunque se saltee el modelo" do
    score = cryptic_type_scores(:anagrama)
    assert_raises(ActiveRecord::StatementInvalid) { score.update_column(:points, 5) }
  end

  test "points_for devuelve los puntos del tipo" do
    assert_equal 200, CrypticTypeScore.points_for("oculta")
  end
end
