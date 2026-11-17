class PlayersController < ApplicationController
  allow_unauthenticated_access

  before_action :ensure_no_active_player!, only: %i[new create]
  before_action :require_current_player!, only: %i[edit update destroy]

  def show
    redirect_to player_signed_in? ? edit_player_path : new_player_path
  end

  def new
    store_return_path
    @player = Player.new
  end

  def create
    @player = Player.new(player_params)

    if @player.save
      remember_player(@player)
      redirect_to consume_return_path || root_path,
                  notice: "Bienvenido/a, #{@player.name}. Ya podés empezar a jugar."
    else
      assign_name_suggestion if @player.name_taken?
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @player = current_player
  end

  def update
    @player = current_player

    if @player.blocked?
      redirect_to edit_player_path,
                  alert: "Este jugador fue bloqueado por un administrador. Podés empezar como otro jugador."
      return
    end

    if @player.update(player_params)
      redirect_to edit_player_path,
                  notice: "Tu nombre se actualizó a #{@player.name}. Se conservan tus puntos, historial y racha."
    else
      assign_name_suggestion(excluding_player_id: @player.id) if @player.name_taken?
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    forget_current_player
    redirect_to new_player_path,
                status: :see_other,
                notice: "Se cerró el acceso al jugador anterior. Elegí un nombre para empezar desde cero."
  end

  private

    def player_params
      params.require(:player).permit(:name)
    end

    def ensure_no_active_player!
      return unless player_signed_in?

      redirect_to edit_player_path,
                  notice: "Ya tenés un jugador activo. Podés cambiar tu nombre o empezar como otro jugador."
    end

    def require_current_player!
      return if player_signed_in?

      redirect_to new_player_path, alert: "Elegí un nombre antes de continuar."
    end

    def assign_name_suggestion(excluding_player_id: nil)
      @suggested_name = NameSuggester.call(@player.name, excluding_player_id: excluding_player_id)
    end

    def store_return_path
      candidate = valid_local_path(params[:return_to])
      session[:return_to_after_player] = candidate if candidate.present?
    end

    def consume_return_path
      valid_local_path(session.delete(:return_to_after_player))
    end

    def valid_local_path(candidate)
      return nil if candidate.blank?

      path = candidate.to_s
      return path if path.start_with?("/") && !path.start_with?("//")

      nil
    end
end
