require "test_helper"

class ErrorHandlingTest < ActionDispatch::IntegrationTest
  class TestErrorController < ApplicationController
    allow_unauthenticated_access

    def not_found_action
      raise ActiveRecord::RecordNotFound, "Objeto no encontrado de prueba"
    end

    def bad_request_action
      params.require(:campo_inexistente)
    end
  end

  setup do
    Rails.application.routes.draw do
      get "/test_not_found" => "error_handling_test/test_error#not_found_action"
      get "/test_bad_request" => "error_handling_test/test_error#bad_request_action"
      root "home#index"
    end
  end

  teardown do
    Rails.application.reload_routes!
  end

  test "rescata ActiveRecord::RecordNotFound con status 404" do
    get "/test_not_found"
    assert_response :not_found
    assert_select "h2", text: /Acertijo sin solución por acá/i
  end

  test "rescata ActionController::ParameterMissing redirigiendo con alerta" do
    get "/test_bad_request"
    assert_response :redirect
    assert_redirected_to root_path
    follow_redirect!
    assert_select ".alert-danger", text: /Solicitud inválida/i
  end
end
