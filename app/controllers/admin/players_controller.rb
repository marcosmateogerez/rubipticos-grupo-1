class Admin::PlayersController < Admin::BaseController
  before_action :set_player, only: %i[block unblock]

  def index
    @players_query = AdminPlayersQuery.new(
      status: params[:status],
      search: params[:q]
    )
    @rows = @players_query.rows
    @counts = @players_query.counts
    @leaderboard_reset_at = @players_query.leaderboard_reset_at
  end

  def block
    @player.block!
    redirect_to admin_players_path(status: params[:status], q: params[:q]),
                status: :see_other,
                notice: "Se bloqueó al jugador «#{@player.name}» y su nombre se agregó a la lista prohibida."
  end

  def unblock
    @player.unblock!
    redirect_to admin_players_path(status: params[:status], q: params[:q]),
                status: :see_other,
                notice: "Se rehabilitó al jugador «#{@player.name}» y su nombre volvió a estar permitido."
  end

  def reset_leaderboard
    GameSetting.current.update!(leaderboard_reset_at: Time.current)
    redirect_to admin_players_path,
                status: :see_other,
                notice: "Se reinició la tabla de posiciones. El historial de partidas y las estadísticas se conservan intactos."
  end

  private

    def set_player
      @player = Player.find(params[:id])
    end
end
