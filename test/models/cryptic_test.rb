require "test_helper"

class CrypticTest < ActiveSupport::TestCase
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
  end

  test "deactivate! lo desactiva sin marcarlo como desactivado por el sincronizador" do
    @cryptic.deactivate!

    assert_not @cryptic.reload.active?
    assert_not @cryptic.deactivated_by_sync?
  end

  test "activate! lo reactiva y limpia la marca del sincronizador" do
    @cryptic.update!(active: false, deactivated_by_sync: true)
    @cryptic.activate!

    assert @cryptic.reload.active?
    assert_not @cryptic.deactivated_by_sync?
  end

  test "ransack solo permite filtrar por los cuatro atributos del panel" do
    assert_equal %w[active difficulty kind origin], Cryptic.ransackable_attributes.sort
  end

  test "ransack ignora un filtro por la respuesta" do
    # Si filtrara, "MATE" no empieza con X y daría 0 resultados
    assert_equal Cryptic.count, Cryptic.ransack(answer_start: "X").result.count
  end
end
