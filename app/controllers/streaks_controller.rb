class StreaksController < ApplicationController
  allow_unauthenticated_access

  before_action :require_current_player!

  def show
    @summary = PlayerStreakSummary.new(current_player)
  end

  private

    def require_current_player!
      return if player_signed_in?

      redirect_to new_player_path(return_to: racha_path),
                  alert: "Elegí un nombre de jugador para ver tu racha e historial."
    end
end

