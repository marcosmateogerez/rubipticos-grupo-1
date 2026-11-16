require "test_helper"

class ChatbotControllerTest < ActionDispatch::IntegrationTest
  test "debe cargar el nodo de inicio por defecto sin autenticación" do
    get chatbot_path
    assert_response :success
    assert_select "turbo-frame#chatbot-frame"
    assert_select ".badge-subtle-ruby", text: /Bienvenida/i
    assert_select "a", text: /¿Qué es un críptico/i
    assert_equal "inicio", session[:chatbot_node]
  end

  test "debe navegar a un nodo específico y actualizar la sesión" do
    get chatbot_node_path(node_id: "tipo_anagrama")
    assert_response :success
    assert_select ".badge-subtle-ruby", text: /Anagrama/i
    assert_select ".clue-box", text: /Saco revuelto/i
    assert_equal "tipo_anagrama", session[:chatbot_node]
  end

  test "debe responder con formato JSON si es solicitado" do
    get chatbot_node_path(node_id: "que_es"), as: :json
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal "que_es", json["id"]
    assert_equal "¿Qué es un críptico?", json["titulo"]
    assert json["opciones"].is_a?(Array)
  end

  test "debe permitir reiniciar el asistente a la bienvenida" do
    get chatbot_node_path(node_id: "tipo_charada")
    assert_equal "tipo_charada", session[:chatbot_node]

    post restart_chatbot_path
    assert_response :redirect
    assert_redirected_to chatbot_path(node_id: "inicio")
    follow_redirect!
    assert_equal "inicio", session[:chatbot_node]
  end

  test "debe cargar todos los 12 tipos de juegos de palabras sin errores" do
    tipos = %w[
      tipo_anagrama tipo_oculta tipo_charada tipo_contenedor
      tipo_inversion tipo_supresion tipo_homofono tipo_doble_definicion
      tipo_iniciales_finales tipo_sustitucion tipo_simbolos tipo_combinada
    ]

    tipos.each do |tipo_id|
      get chatbot_node_path(node_id: tipo_id)
      assert_response :success, "Falló al cargar el nodo #{tipo_id}"
      assert_select "turbo-frame#chatbot-frame"
    end
  end
end
