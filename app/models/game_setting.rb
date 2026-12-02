class GameSetting < ApplicationRecord
  DEFAULT_SOURCE_URL = "https://ecorrons.github.io/cryptics-api".freeze
  DEFAULT_WELCOME_TEXT = "Bienvenido a Rubípticos, el juego de crípticos en español.".freeze

  validates :source_url, presence: true,
                         format: { with: %r{\Ahttps?://\S+\z}, message: "debe empezar con http:// o https://" }

  validates :welcome_text, presence: true
  # La única fila de configuración. Si no existe, la crea.

  def self.current
    first_or_create!(id: 1, source_url: DEFAULT_SOURCE_URL, welcome_text: DEFAULT_WELCOME_TEXT)
  end
end
