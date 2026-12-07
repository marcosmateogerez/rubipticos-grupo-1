require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "debe acceder a la página de inicio pública sin autenticación" do
    get root_url
    assert_response :success
    assert_select "h1", text: /crípticos/i
    assert_select "nav" do
      assert_select "a", text: /Jugar/i
      assert_select "a", text: /Mi racha/i
      assert_select "a", text: /Tabla de posiciones/i
      assert_select "button", text: /Cómo se juega/i
    end
  end

  test "debe incluir el botón para cambiar el tema en el layout" do
    get root_url
    assert_response :success
    assert_select "button[data-controller='dark-mode']"
  end

    test "muestra el texto de bienvenida que configura el admin" do
    GameSetting.current.update!(welcome_text: "Hola, bienvenidos al torneo de crípticos")

    get root_url

    assert_response :success
    assert_includes response.body, "Hola, bienvenidos al torneo de crípticos"
  end
end
