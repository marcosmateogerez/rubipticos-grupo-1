require "test_helper"

class ErrorsControllerTest < ActionDispatch::IntegrationTest
  test "debe responder 404 en /404" do
    get "/404"
    assert_response :not_found
    assert_select "h2", text: /Acertijo sin solución por acá/i
  end

  test "debe responder 422 en /422" do
    get "/422"
    assert_response :unprocessable_entity
    assert_select "h2", text: /La solicitud fue rechazada/i
  end

  test "debe responder 500 en /500" do
    get "/500"
    assert_response :internal_server_error
    assert_select "h2", text: /Ocurrió un error inesperado/i
  end

  test "debe responder formato JSON para 404" do
    get "/404", as: :json
    assert_response :not_found
    json = JSON.parse(response.body)
    assert_includes json["error"], "404"
  end
end
