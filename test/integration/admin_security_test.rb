require "test_helper"

# Nadie entra a /admin sin permiso, aunque escriba la URL a mano.
class AdminSecurityTest < ActionDispatch::IntegrationTest
  # Todas las rutas de /admin (salida de bin/rails routes -g admin).
  # PUT no se repite: va a la misma acción que PATCH.
  ADMIN_ROUTES = [
    [ :get,   "/admin" ],
    [ :get,   "/admin/statistics" ],
    [ :get,   "/admin/sync_runs" ],
    [ :post,  "/admin/sync_runs" ],
    [ :get,   "/admin/sync_runs/1" ],
    [ :get,   "/admin/scoring/edit" ],
    [ :patch, "/admin/scoring" ],
    [ :get,   "/admin/settings/edit" ],
    [ :patch, "/admin/settings" ],
    [ :get,   "/admin/cryptics" ],
    [ :patch, "/admin/cryptics/1/activate" ],
    [ :patch, "/admin/cryptics/1/deactivate" ],
    [ :get,   "/admin/players" ],
    [ :patch, "/admin/players/1/block" ],
    [ :patch, "/admin/players/1/unblock" ],
    [ :post,  "/admin/players/reset_leaderboard" ],
    [ :get,   "/admin/users" ],
    [ :get,   "/admin/users/new" ],
    [ :post,  "/admin/users" ],
    [ :get,   "/admin/users/1/edit" ],
    [ :patch, "/admin/users/1" ]
  ].freeze

  # Lo único que puede usar un editor de puntajes (ver app/models/ability.rb).
  EDITOR_ROUTES = [
    [ :get,   "/admin" ],
    [ :get,   "/admin/scoring/edit" ],
    [ :patch, "/admin/scoring" ]
  ].freeze

  test "sin sesión, toda ruta de /admin manda al login" do
    ADMIN_ROUTES.each do |verb, path|
      process verb, path
      assert_redirected_to new_session_path, "#{verb.upcase} #{path} no pidió login"
    end
  end

  test "el editor de puntajes recibe el 403 propio fuera de Puntajes" do
    sign_in_as users(:editor)

    (ADMIN_ROUTES - EDITOR_ROUTES).each do |verb, path|
      process verb, path
      assert_response :forbidden, "#{verb.upcase} #{path} dejó pasar al editor"
      assert_includes response.body, "Tu usuario no tiene permisos",
                      "#{verb.upcase} #{path} no mostró la página 403 propia"
    end
  end

  test "el editor de puntajes sí entra al panel y a Puntajes" do
    sign_in_as users(:editor)

    get "/admin"
    assert_response :success

    get "/admin/scoring/edit"
    assert_response :success
  end

  test "el admin entra a todas las pantallas del panel" do
    sign_in_as users(:admin)

    [ "/admin", "/admin/statistics", "/admin/cryptics", "/admin/sync_runs", "/admin/scoring/edit",
      "/admin/settings/edit", "/admin/users", "/admin/users/new", "/admin/players" ].each do |path|
      get path
      assert_response :success, "GET #{path} no dejó pasar al admin"
    end
  end

  test "un usuario desactivado no entra y se le cierra la sesión" do
    sign_in_as users(:inactive)

    assert_difference("Session.count", -1) do
      get "/admin/users"
    end
    assert_redirected_to new_session_path
    assert_equal "Tu usuario está desactivado.", flash[:alert]

    get "/admin/users"
    assert_redirected_to new_session_path
  end
   test "un usuario desactivado no puede entrar desde el formulario de login" do
    post session_path, params: { email_address: users(:inactive).email_address, password: "password" }

    follow_redirect!
    assert_redirected_to new_session_path
    assert_equal "Tu usuario está desactivado.", flash[:alert]

    get "/admin"
    assert_redirected_to new_session_path
  end
end
