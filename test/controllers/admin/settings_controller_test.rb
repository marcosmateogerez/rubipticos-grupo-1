require "test_helper"

class Admin::SettingsControllerTest < ActionDispatch::IntegrationTest
  test "sin sesión redirige al login" do
    get edit_admin_settings_path
    assert_redirected_to new_session_path
  end

  test "el editor de puntajes recibe 403" do
    sign_in_as users(:editor)
    get edit_admin_settings_path
    assert_response :forbidden
  end

  test "el admin guarda una URL y un texto válidos" do
    sign_in_as users(:admin)
    patch admin_settings_path, params: { game_setting: { source_url: "https://ejemplo.com/api", welcome_text: "Hola" } }

    assert_redirected_to edit_admin_settings_path
    assert_equal "https://ejemplo.com/api", GameSetting.current.source_url
  end

  test "con una URL inválida no guarda y muestra el error" do
    sign_in_as users(:admin)
    patch admin_settings_path, params: { game_setting: { source_url: "ftp://algo", welcome_text: "Hola" } }

    assert_response :unprocessable_content
    assert_equal "https://ecorrons.github.io/cryptics-api", GameSetting.current.source_url
    assert_select ".invalid-feedback", /URL de la fuente/
  end
end
