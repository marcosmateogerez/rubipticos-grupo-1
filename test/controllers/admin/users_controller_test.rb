require "test_helper"

class Admin::UsersControllerTest < ActionDispatch::IntegrationTest
  # Seguridad

  test "sin sesión redirige al login" do
    get admin_users_path
    assert_redirected_to new_session_path
  end

  test "el editor de puntajes recibe 403 y no puede crear usuarios" do
    sign_in_as users(:editor)

    get admin_users_path
    assert_response :forbidden

    assert_no_difference "User.count" do
      post admin_users_path, params: { user: { email_address: "intruso@example.com", password: "clave1234",
                                               password_confirmation: "clave1234", role: "admin" } }
    end
    assert_response :forbidden
  end

  # Listado y alta

  test "el admin ve el listado" do
    sign_in_as users(:admin)
    get admin_users_path

    assert_response :success
    assert_select "td", text: /editor@example.com/
  end

  test "el admin crea un usuario con el rol elegido" do
    sign_in_as users(:admin)

    assert_difference "User.count", 1 do
      post admin_users_path, params: { user: { email_address: "nuevo@example.com", password: "clave1234",
                                               password_confirmation: "clave1234", role: "admin", active: "1" } }
    end
    assert_redirected_to admin_users_path
    assert User.find_by(email_address: "nuevo@example.com").admin?
  end

  test "con datos inválidos no crea y vuelve a mostrar el formulario con errores" do
    sign_in_as users(:admin)

    assert_no_difference "User.count" do
      post admin_users_path, params: { user: { email_address: "sin-arroba", password: "corta",
                                               password_confirmation: "corta", role: "score_editor" } }
    end
    assert_response :unprocessable_content
    assert_select ".invalid-feedback"
  end

  # Edición

  test "el admin cambia el rol y desactiva a otro usuario" do
    sign_in_as users(:admin)
    editor = users(:editor)

    patch admin_user_path(editor), params: { user: { role: "admin", active: "0" } }

    assert_redirected_to admin_users_path
    editor.reload
    assert editor.admin?
    assert_not editor.active?
  end

  test "editar sin escribir contraseña conserva la anterior" do
    sign_in_as users(:admin)
    editor = users(:editor)

    patch admin_user_path(editor), params: { user: { email_address: "editor2@example.com",
                                                     password: "", password_confirmation: "" } }

    assert_equal "editor2@example.com", editor.reload.email_address
    assert editor.authenticate("password")
  end

  test "nadie puede cambiarse su propio rol ni desactivarse, aunque mande los campos a mano" do
    admin = users(:admin)
    sign_in_as admin

    patch admin_user_path(admin), params: { user: { email_address: admin.email_address,
                                                    role: "score_editor", active: "0" } }

    admin.reload
    assert admin.admin?
    assert admin.active?
  end

  test "al editarse a sí mismo, el formulario no muestra rol ni estado" do
    admin = users(:admin)
    sign_in_as admin
    get edit_admin_user_path(admin)

    assert_select "select[name='user[role]']", count: 0
    assert_select "input[name='user[active]']", count: 0
  end
end
