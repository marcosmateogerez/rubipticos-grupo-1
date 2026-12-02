require "test_helper"

class CrypticStatsQueryTest < ActiveSupport::TestCase
  setup do
    @cryptic = Cryptic.create!(
      source_id: "test-oculta-1",
      statement: "La cama tejida esconde la infusión argentina",
      enumeration: "(4)",
      answer: "MATE",
      definitions: [ "la infusión argentina" ],
      indicators: [ "esconde" ],
      material: [ "cama tejida" ],
      kind: "oculta",
      difficulty: "facil"
    )
    @start = Time.zone.local(2026, 11, 25, 12, 0, 0)
  end

  test "calcula veces jugado, porcentaje resuelto y tiempo promedio de las resueltas" do
    ana, beto, caro = %w[Ana Beto Caro].map { |name| Player.create!(name: name) }
    Game.create!(player: ana, cryptic: @cryptic, started_at: @start, solved_at: @start + 60)
    Game.create!(player: beto, cryptic: @cryptic, started_at: @start, solved_at: @start + 120)
    Game.create!(player: caro, cryptic: @cryptic, started_at: @start, gave_up_at: @start + 30)

    stats = CrypticStatsQuery.call([ @cryptic.id ])[@cryptic.id]

    assert_equal 3, stats[:played]
    assert_equal 66.7, stats[:solve_rate]
    assert_equal 90, stats[:avg_seconds]
  end

  test "un críptico sin partidas no aparece en el resultado" do
    assert_empty CrypticStatsQuery.call([ @cryptic.id ])
  end
end
