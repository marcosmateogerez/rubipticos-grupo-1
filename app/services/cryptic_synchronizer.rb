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
    @created = 0
    @updated = 0
    @rejected = []
  end

  # Devuelve el SyncRun con el informe de la sincronización.
  def call
    data = fetch_catalog
    version = data["version"].to_s

    # Regla 2: misma versión que la última sincronización exitosa → "Sin cambios"
    return register(status: "sin_cambios", version: version) if version == last_successful_version

    # Regla 3: crear o actualizar cada críptico por su id de la fuente
    data["cripticos"].each { |item| sync_cryptic(item) }

    register(status: "exitosa", version: version)
  rescue FetchError => e
    # Regla 1: error de red o JSON inválido → no se tocó nada, se informa el error
    register(status: "error", error_details: [ { "motivo" => e.message } ])
  end

  private

    def catalog_url
      base = GameSetting.current.source_url.chomp("/")
      "#{base}#{CATALOG_PATH}"
    end

    def fetch_catalog
      uri = URI.parse(catalog_url)
      response = Net::HTTP.start(uri.host, uri.port,
                                 use_ssl: uri.scheme == "https",
                                 open_timeout: TIMEOUT,
                                 read_timeout: TIMEOUT) do |http|
        http.get(uri.request_uri)
      end

      raise FetchError, "La fuente respondió con el código #{response.code}" unless response.is_a?(Net::HTTPSuccess)

      data = JSON.parse(response.body)
      unless data.is_a?(Hash) && data["version"].present? && data["cripticos"].is_a?(Array)
        raise FetchError, "El JSON no tiene el formato esperado (version y cripticos)"
      end

      data
    rescue JSON::ParserError
      raise FetchError, "El JSON de la fuente no es válido"
    rescue Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, URI::InvalidURIError => e
      raise FetchError, "No se pudo conectar con la fuente: #{e.message}"
    end

    def last_successful_version
      SyncRun.exitosa.order(:created_at).last&.version
    end

    def sync_cryptic(item)
      unless item.is_a?(Hash)
        @rejected << { "id" => nil, "motivo" => "El elemento no es un críptico válido" }
        return
      end

      cryptic = Cryptic.find_or_initialize_by(source_id: item["id"].to_s)
      cryptic.assign_attributes(attributes_from(item))
      return unless cryptic.changed? # existe y no cambió nada → no se toca

      new_record = cryptic.new_record?
      if cryptic.save
        new_record ? @created += 1 : @updated += 1
      else
        @rejected << { "id" => item["id"], "motivo" => cryptic.errors.full_messages.join(", ") }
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
        rejected_count: @rejected.size,
        error_details: error_details || @rejected
      )
    end
end
