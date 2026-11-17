module CurrentPlayer
  extend ActiveSupport::Concern

  PLAYER_COOKIE_KEY = :player_token

  included do
    before_action :resume_player_identity
    helper_method :current_player, :player_signed_in?
  end

  private
    def current_player
      resume_player_identity
    end

    def player_signed_in?
      current_player.present?
    end

    def resume_player_identity
      return Current.player if defined?(@current_player_loaded) && @current_player_loaded

      @current_player_loaded = true
      Current.player = find_player_by_signed_cookie
    end

    def find_player_by_signed_cookie
      token = cookies.signed[PLAYER_COOKIE_KEY]
      return nil if token.blank?
      return nil unless Player.table_exists?

      Player.find_by(token: token)
    rescue ActiveRecord::StatementInvalid
      nil
    end

    def remember_player(player)
      @current_player_loaded = true
      Current.player = player
      cookies.signed.permanent[PLAYER_COOKIE_KEY] = {
        value: player.token,
        httponly: true,
        same_site: :lax
      }
    end

    def forget_current_player
      @current_player_loaded = true
      Current.player = nil
      cookies.delete(PLAYER_COOKIE_KEY)
    end
end
