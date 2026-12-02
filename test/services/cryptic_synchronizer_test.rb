require "test_helper"

# Sincronizador de prueba: en lugar de hablar con la red, devuelve una respuesta
# armada a mano o lanza el error que le pidamos. Todo lo demás es el código real.
class FakeCrypticSynchronizer < CrypticSynchronizer
  def initialize(response: nil, error: nil, user: nil)
    super(user: user)
    @response = response
    @error = error
  end

  private

    def perform_request(_uri)
      raise @error if @error

      @response
    end
end

class CrypticSynchronizerTest < ActiveSupport::TestCase
  def item(id, overrides = {})
    {
      "id" => id,
      "enunciado" => "Amor loco da una fruta del bosque",
      "enumeracion" => "(4)",
      "respuesta" => "MORA",
      "definiciones" => [ "una fruta del bosque" ],
      "indicadores" => [ "loco" ],
      "material" => [ "Amor" ],
      "tipo" => "anagrama",
      "dificultad" => "facil",
      "ayuda" => "Reordená las letras.",
      "explicacion" => "AMOR desordenado da MORA.",
      "autor" => "Cátedra"
    }.merge(overrides)
  end

  def catalog(version, items)
    [ 200, { "version" => version, "cripticos" => items }.to_json ]
  end

  def sync(response = nil, error: nil)
    FakeCrypticSynchronizer.new(response: response, error: error).call
  end

  # --- Reglas 3 y 6: alta y registro ---

  test "Crea los crípticos válidos y registra una sincronización exitosa" do
    run = sync(catalog("v1", [ item("cr-1"), item("cr-2") ]))

    assert_equal "exitosa", run.status
    assert_equal "v1", run.version
    assert_equal 2, run.created_count
    assert_equal 2, Cryptic.count
    assert_nil run.user
  end

  test "Actualiza un críptico existente si cambió en la fuente" do
    sync(catalog("v1", [ item("cr-1") ]))
    run = sync(catalog("v2", [ item("cr-1", "ayuda" => "Ayuda nueva") ]))

    assert_equal 1, run.updated_count
    assert_equal "Ayuda nueva", Cryptic.find_by(source_id: "cr-1").help
  end

  # --- Regla 2 e idempotencia ---

  test "Devuelve sin cambios si la versión es la misma que la última exitosa" do
    sync(catalog("v1", [ item("cr-1") ]))
    run = sync(catalog("v1", [ item("cr-1"), item("cr-2") ]))

    assert_equal "sin_cambios", run.status
    assert_equal 1, Cryptic.count
  end

  test "Es idempotente: una versión nueva con los mismos datos no crea ni actualiza nada" do
    sync(catalog("v1", [ item("cr-1"), item("cr-2") ]))
    run = sync(catalog("v2", [ item("cr-1"), item("cr-2") ]))

    assert_equal "exitosa", run.status
    assert_equal 0, run.created_count
    assert_equal 0, run.updated_count
  end

  # --- Regla 4: inválidos ---

  test "Rechaza los inválidos con su id y motivo, y procesa los demás" do
    run = sync(catalog("v1", [ item("cr-1"), item("cr-2", "respuesta" => "MORAS") ]))

    assert_equal 1, run.created_count
    assert_equal 1, run.rejected_count
    assert_equal "cr-2", run.error_details.first["id"]
    assert run.error_details.first["reason"].present?
    assert_nil Cryptic.find_by(source_id: "cr-2")
  end

  test "Rechaza un id repetido en la fuente sin pisar al primero" do
    run = sync(catalog("v1", [ item("cr-1"), item("cr-1", "ayuda" => "Otra ayuda") ]))

    assert_equal 1, run.created_count
    assert_equal 1, run.rejected_count
    assert_equal "Id repetido en la fuente", run.error_details.first["reason"]
    assert_equal "Reordená las letras.", Cryptic.find_by(source_id: "cr-1").help
  end

  # --- Regla 5: desactivación y reactivación ---

  test "Desactiva los que ya no vienen y los reactiva si vuelven" do
    sync(catalog("v1", [ item("cr-1"), item("cr-2") ]))

    run = sync(catalog("v2", [ item("cr-1") ]))
    cr2 = Cryptic.find_by(source_id: "cr-2")
    assert_equal 1, run.deactivated_count
    assert_not cr2.active?
    assert cr2.deactivated_by_sync?

    sync(catalog("v3", [ item("cr-1"), item("cr-2") ]))
    assert cr2.reload.active?
    assert_not cr2.deactivated_by_sync?
  end

  test "No reactiva un críptico que un admin desactivó a mano" do
    sync(catalog("v1", [ item("cr-1") ]))
    Cryptic.find_by(source_id: "cr-1").update!(active: false)

    sync(catalog("v2", [ item("cr-1") ]))

    assert_not Cryptic.find_by(source_id: "cr-1").active?
  end

  # --- Regla 1: errores, sin tocar nada ---

  test "Si la red falla, informa el error y no toca los crípticos" do
    sync(catalog("v1", [ item("cr-1") ]))
    run = sync(error: SocketError.new("getaddrinfo failed"))

    assert_equal "error", run.status
    assert_match "No se pudo conectar", run.error_details.first["reason"]
    assert Cryptic.find_by(source_id: "cr-1").active?
  end

  test "Si se agota el tiempo de espera, informa el error" do
    run = sync(error: Net::OpenTimeout.new)

    assert_equal "error", run.status
    assert_equal 0, Cryptic.count
  end

  test "Si la fuente responde con un código de error, lo informa" do
    run = sync([ 404, "Not Found" ])

    assert_equal "error", run.status
    assert_match "404", run.error_details.first["reason"]
  end

  test "Si el JSON no es válido, lo informa" do
    run = sync([ 200, "{esto no es json" ])

    assert_equal "error", run.status
    assert_match "no es válido", run.error_details.first["reason"]
  end

  test "Si el JSON no tiene version y cripticos, lo informa" do
    run = sync([ 200, { "otra" => "cosa" }.to_json ])

    assert_equal "error", run.status
    assert_match "formato esperado", run.error_details.first["reason"]
  end
end
