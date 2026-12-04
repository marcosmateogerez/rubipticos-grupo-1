require "test_helper"

class Admin::CrypticsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @oculta = create_cryptic("test-oculta")
    @anagrama = create_cryptic("test-anagrama",
                               statement: "Roma revuelta es pasión", answer: "AMOR",
                               definitions: [ "pasión" ], indicators: [ "revuelta" ], material: [ "Roma" ],
                               kind: "anagrama", difficulty: "medio")
  end

  # Seguridad

  test "sin sesión redirige al login y no desactiva" do
    get admin_cryptics_path
    assert_redirected_to new_session_path

    patch deactivate_admin_cryptic_path(@oculta)
    assert_redirected_to new_session_path
    assert @oculta.reload.active?
  end

  test "el editor de puntajes recibe 403 al listar y al desactivar" do
    sign_in_as users(:editor)

    get admin_cryptics_path
    assert_response :forbidden

    patch deactivate_admin_cryptic_path(@oculta)
    assert_response :forbidden
    assert @oculta.reload.active?
  end

  test "un id inexistente muestra la página 404 propia" do
    sign_in_as users(:admin)
    patch activate_admin_cryptic_path(id: 999_999)
    assert_response :not_found
  end

  # Listado y filtros

  test "el admin ve todos los crípticos" do
    sign_in_as users(:admin)
    get admin_cryptics_path

    assert_response :success
    assert_select "code", text: "test-oculta"
    assert_select "code", text: "test-anagrama"
  end

  test "filtra por tipo" do
    sign_in_as users(:admin)
    get admin_cryptics_path, params: { q: { kind_eq: "anagrama" } }

    assert_select "code", text: "test-anagrama"
    assert_select "code", text: "test-oculta", count: 0
  end

  test "filtra por estado inactivo" do
    @anagrama.deactivate!
    sign_in_as users(:admin)
    get admin_cryptics_path, params: { q: { active_eq: "false" } }

    assert_select "code", text: "test-anagrama"
    assert_select "code", text: "test-oculta", count: 0
  end

  test "pagina de a 20" do
    19.times { |i| create_cryptic("test-extra-#{i}") }   # 2 del setup + 19 = 21
    sign_in_as users(:admin)

    get admin_cryptics_path
    assert_select "tbody tr", 20

    get admin_cryptics_path, params: { page: 2 }
    assert_select "tbody tr", 1
  end

  test "muestra las estadísticas de un críptico jugado" do
    start = Time.zone.local(2026, 11, 25, 12, 0, 0)
    Game.create!(player: Player.create!(name: "Ana"), cryptic: @oculta, started_at: start, solved_at: start + 95)
    sign_in_as users(:admin)
    get admin_cryptics_path

    assert_select "td", text: "100.0 %"
    assert_select "td", text: "1m 35s"
  end

  # Activar y desactivar

  test "el admin desactiva un críptico" do
    sign_in_as users(:admin)
    patch deactivate_admin_cryptic_path(@oculta)

    assert_response :see_other
    assert_redirected_to admin_cryptics_path
    assert_not @oculta.reload.active?
    assert_not @oculta.deactivated_by_sync?
  end

  test "el admin activa un críptico que había desactivado el sincronizador" do
    @oculta.update!(active: false, deactivated_by_sync: true)
    sign_in_as users(:admin)
    patch activate_admin_cryptic_path(@oculta)

    assert_redirected_to admin_cryptics_path
    assert @oculta.reload.active?
    assert_not @oculta.deactivated_by_sync?
  end

  private

  # Críptico válido de tipo "oculta" ("cama tejida" esconde MATE); attributes pisa lo que haga falta
  def create_cryptic(source_id, **attributes)
    Cryptic.create!({
      source_id: source_id,
      statement: "La cama tejida esconde la infusión argentina",
      enumeration: "(4)",
      answer: "MATE",
      definitions: [ "la infusión argentina" ],
      indicators: [ "esconde" ],
      material: [ "cama tejida" ],
      kind: "oculta",
      difficulty: "facil"
    }.merge(attributes))
  end
end
