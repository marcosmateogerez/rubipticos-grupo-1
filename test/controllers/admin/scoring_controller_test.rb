require "test_helper"

class Admin::ScoringControllerTest < ActionDispatch::IntegrationTest
  test "sin sesión redirige al login" do
    get edit_admin_scoring_path
    assert_redirected_to new_session_path
  end

  test "el editor de puntajes ve la pantalla y la sección en el menú" do
    sign_in_as users(:editor)
    get edit_admin_scoring_path

    assert_response :success
    assert_select "h1", /Puntos por tipo/
    assert_select "a[href=?]", edit_admin_scoring_path
  end

  test "el admin también puede entrar" do
    sign_in_as users(:admin)
    get edit_admin_scoring_path
    assert_response :success
  end

  test "guarda valores válidos y redirige" do
    sign_in_as users(:editor)
    score = cryptic_type_scores(:anagrama)

    patch admin_scoring_path, params: { scoring: { cryptic_type_scores: { score.id => { points: 300 } } } }

    assert_redirected_to edit_admin_scoring_path
    assert_equal 300, score.reload.points
  end

  test "con un valor inválido no guarda y muestra el error" do
    sign_in_as users(:editor)
    score = cryptic_type_scores(:anagrama)

    patch admin_scoring_path, params: { scoring: { cryptic_type_scores: { score.id => { points: 5 } } } }

    assert_response :unprocessable_content
    assert_equal 100, score.reload.points
    assert_select ".invalid-feedback", /Puntos/
  end
end
