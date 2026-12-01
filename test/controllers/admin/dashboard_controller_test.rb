require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  test "sin sesión redirige al login" do
    get admin_root_path
    assert_redirected_to new_session_path
  end

  test "el admin ve el panel con la sección de estadísticas" do
    sign_in_as users(:admin)
    get admin_root_path
    assert_response :success
    assert_select "a[href=?]", admin_statistics_path
  end

  test "el editor de puntajes ve el panel sin la sección de estadísticas" do
    sign_in_as users(:editor)
    get admin_root_path
    assert_response :success
    assert_select "a[href=?]", admin_statistics_path, count: 0
  end

  test "el editor de puntajes recibe 403 si escribe la URL de estadísticas" do
    sign_in_as users(:editor)
    get admin_statistics_path
    assert_response :forbidden
  end

  test "un usuario desactivado vuelve al login" do
    sign_in_as users(:inactive)
    get admin_root_path
    assert_redirected_to new_session_path
  end
end
