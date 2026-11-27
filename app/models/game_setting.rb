class GameSetting < ApplicationRecord
  DEFAULT_SOURCE_URL = "https://ecorrons.github.io/cryptics-api".freeze

  validates :source_url, presence: true,
                         format: { with: %r{\Ahttps?://\S+\z}, message: "debe empezar con http:// o https://" }

  # La única fila de configuración. Si no existe, la crea.
  def self.current
    first_or_create!(id: 1, source_url: DEFAULT_SOURCE_URL)
  end
end
