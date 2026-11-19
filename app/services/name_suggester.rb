# Genera variantes disponibles cuando un nombre de jugador ya está en uso.
class NameSuggester
  MAX_SEQUENTIAL_ATTEMPTS = 1000

  def self.call(desired_name, excluding_player_id: nil)
    new(desired_name, excluding_player_id: excluding_player_id).call
  end

  def initialize(desired_name, excluding_player_id: nil)
    @base = desired_name.to_s.strip
    @excluding_player_id = excluding_player_id
  end

  def call
    return nil if @base.length < Player::NAME_MIN_LENGTH
    return nil if BlockedName.blocked?(@base)

    2.upto(MAX_SEQUENTIAL_ATTEMPTS + 1) do |number|
      candidate = build_candidate("_#{number}")
      return candidate if available?(candidate)
    end

    fallback = build_candidate("_#{SecureRandom.alphanumeric(4).downcase}")
    available?(fallback) ? fallback : nil
  end

  private

    def build_candidate(suffix)
      max_base_length = Player::NAME_MAX_LENGTH - suffix.length
      return nil if max_base_length < 1

      truncated_base = @base.slice(0, max_base_length).to_s.rstrip
      return nil if truncated_base.empty?

      "#{truncated_base}#{suffix}"
    end

    def available?(candidate)
      return false if candidate.blank?

      Player.name_available?(candidate, excluding_id: @excluding_player_id)
    end
end
