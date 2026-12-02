require "net/http"

class CrypticSynchronizer
  CATALOG_PATH = "/v1/cryptics.json"
  TIMEOUT = 10

  class FetchError < StandardError; end

  def self.call(user: nil)
    new(user: user).call
  end

  def initialize(user: nil)
    @user = user
    reset_counters
  end

  # Devuelve el SyncRun con el informe de la sincronización.
  def call
    data = fetch_catalog
    version = data["version"].to_s

    # Regla 2: misma versión que la última sincronización exitosa → "Sin cambios"
    return register(status: "sin_cambios", version: version) if version == last_successful_version

    # Todo o nada: si algo falla al guardar, se deshace la sincronización entera
    ActiveRecord::Base.transaction do
      # Reglas 3 y 4: crear/actualizar cada críptico, salteando los inválidos
      data["cripticos"].each { |item| sync_cryptic(item) }
      # Regla 5: los que ya no vienen en la fuente se desactivan (nunca se borran)
      @deactivated = deactivate_missing(data["cripticos"])
      # Regla 6: registro de la sincronización
      register(status: "exitosa", version: version)
    end
    rescue FetchError => e
    # Regla 1: error de red o JSON inválido → no se tocó nada
    register(status: "error", error_details: [ { "reason" => e.message } ])
    rescue ActiveRecord::ActiveRecordError => e
    # Falló la base a mitad de camino: la transacción ya deshizo todo
    reset_counters
    register(status: "error", error_details: [ { "reason" => "Error al guardar en la base: #{e.message}" } ])
  end

  private

    def catalog_url
      base = GameSetting.current.source_url.chomp("/")
      "#{base}#{CATALOG_PATH}"
    end

    def fetch_catalog
          status, body = perform_request(URI.parse(catalog_url))
          raise FetchError, "La fuente respondió con el código #{status}" unless (200..299).cover?(status)

          data = JSON.parse(body)
          unless data.is_a?(Hash) && data["version"].present? && data["cripticos"].is_a?(Array)
            raise FetchError, "El JSON no tiene el formato esperado (version y cripticos)"
          end

          data
        rescue JSON::ParserError
          raise FetchError, "El JSON de la fuente no es válido"
        rescue Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, URI::InvalidURIError => e
          raise FetchError, "No se pudo conectar con la fuente: #{e.message}"
    end

    # Único punto que habla con la red: devuelve [código HTTP, cuerpo].
    # Los tests lo reemplazan para simular la API sin conexión.
    def perform_request(uri)
        response = Net::HTTP.start(uri.host, uri.port,
                                  use_ssl: uri.scheme == "https",
                                  open_timeout: TIMEOUT,
                                  read_timeout: TIMEOUT) do |http|
          http.get(uri.request_uri)
        end
        [ response.code.to_i, response.body ]
    end

    def last_successful_version
      SyncRun.exitosa.order(:created_at).last&.version
    end

    def deactivate_missing(items)
      incoming_ids = items.filter_map { |item| item["id"].to_s if item.is_a?(Hash) }
      Cryptic.active.where.not(source_id: incoming_ids)
         .update_all(active: false, deactivated_by_sync: true, updated_at: Time.current)
    end

    def reset_counters
      @created = 0
      @updated = 0
      @deactivated = 0
      @rejected = []
      @seen_ids = Set.new
    end

    def sync_cryptic(item)
      unless item.is_a?(Hash)
        @rejected << { "id" => nil, "reason" => "El elemento no es un críptico válido" }
        return
      end

      source_id = item["id"].to_s

      # Un id repetido en la misma fuente es un error: se rechaza el segundo
      if source_id.present? && @seen_ids.include?(source_id)
        @rejected << { "id" => item["id"], "reason" => "Id repetido en la fuente" }
        return
      end
      @seen_ids << source_id

      cryptic = Cryptic.find_or_initialize_by(source_id: source_id)
      cryptic.assign_attributes(attributes_from(item))

      # Si lo había desactivado la sincronización y volvió a la fuente, se reactiva.
      # Si lo desactivó un admin a mano (deactivated_by_sync = false), no se toca.
      cryptic.assign_attributes(active: true, deactivated_by_sync: false) if cryptic.deactivated_by_sync?

      return unless cryptic.changed?

      new_record = cryptic.new_record?
      if cryptic.save
        new_record ? @created += 1 : @updated += 1
      else
        @rejected << { "id" => item["id"], "reason" => cryptic.errors.full_messages.join(", ") }
      end
    end

    # Traduce los campos del JSON (en castellano) a las columnas de la tabla
    def attributes_from(item)
      {
        statement:   item["enunciado"],
        enumeration: item["enumeracion"],
        answer:      item["respuesta"],
        definitions: Array(item["definiciones"]),
        indicators:  Array(item["indicadores"]),
        material:    Array(item["material"]),
        kind:        item["tipo"],
        difficulty:  item["dificultad"],
        help:        item["ayuda"],
        explanation: item["explicacion"],
        author:      item["autor"],
        origin:      item["autor"] == "Cátedra" ? "catedra" : "propio"
      }
    end

    def register(status:, version: nil, error_details: nil)
      SyncRun.create!(
        user: @user,
        status: status,
        version: version,
        created_count: @created,
        updated_count: @updated,
        deactivated_count: @deactivated,
        rejected_count: @rejected.size,
        error_details: error_details || @rejected
      )
    end
end
