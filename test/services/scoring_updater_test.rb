require "test_helper"

class ScoringUpdaterTest < ActiveSupport::TestCase
  test "guarda puntos y multiplicadores válidos" do
    score = cryptic_type_scores(:anagrama)
    multiplier = difficulty_multipliers(:medio)

    updater = ScoringUpdater.new(
      points: { score.id.to_s => { "points" => "250" } },
      multipliers: { multiplier.id.to_s => { "multiplier" => "2.5" } }
    )

    assert updater.call
    assert_equal 250, score.reload.points
    assert_equal 2.5, multiplier.reload.multiplier
  end

  test "si un valor es inválido no guarda ninguno" do
    score = cryptic_type_scores(:anagrama)
    multiplier = difficulty_multipliers(:medio)

    updater = ScoringUpdater.new(
      points: { score.id.to_s => { "points" => "250" } },
      multipliers: { multiplier.id.to_s => { "multiplier" => "9" } }
    )

    assert_not updater.call
    assert_equal 100, score.reload.points
    assert_equal 2, multiplier.reload.multiplier
  end
end
