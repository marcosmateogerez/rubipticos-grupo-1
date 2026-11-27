class GamesController < ApplicationController
  allow_unauthenticated_access
  before_action :require_player
  def new
    render "games/new"
  end
  def create
    @difficulty = params[:difficulty]
    @game = GameStarter.iniciar(current_player, @difficulty)
    if @game.nil?
      redirect_to partidas_path, alert: "No hay crípticos disponibles para esa dificultad."
      return
    end
    @cryptic = @game.cryptic
    @intentos_restantes = @game.intentos_restantes
    @tiempo_inicio = @game.started_at.to_i
    @pistas_usadas = @game.hints_used
    render "games/show"
  end

  def validar_intento
    @game = current_player.games.find(params[:game_id])
    unless @game.en_curso?
      redirect_to partidas_path, alert: "Esa partida ya finalizó."
      return
    end
    @cryptic = @game.cryptic
    @difficulty = @cryptic.difficulty
    @tiempo_inicio = @game.started_at.to_i
    @pistas_usadas = params[:pistas_usadas].to_i.clamp(0, Game::MAX_HINTS)
    respuesta_usuario = params[:answer]
    if normalizar(respuesta_usuario) == normalizar(@cryptic.answer)
      ahora = Time.current
      @tiempo_transcurrido = (ahora - @game.started_at).to_i
      @racha = 1 # Por ahora asumimos 1 día de racha para probar
      @puntaje = ScoreCalculator.calcular(
        @cryptic,
        @difficulty,
        @tiempo_transcurrido,
        @pistas_usadas,
        @racha
      )
      @game.update!(
        solved_at: ahora,
        attempts_count: @game.attempts_count + 1,
        hints_used: @pistas_usadas,
        points: @puntaje
      )
      render "games/exito"
    else
      @game.attempts_count += 1
      @game.hints_used = @pistas_usadas
      @intentos_restantes = @game.intentos_restantes
      if @intentos_restantes <= 0
        @game.gave_up_at = Time.current
        @game.save!
        @mensaje = "Lo siento perdiste, no te quedan más intentos"
        render "games/fracaso"
      else
        @game.save!
        @error_mensaje = "Respuesta incorrecta. ¡Probá de nuevo!"
        render "games/show"
      end
    end
  end

  def calcular_puntaje
  end

  def rendirse
    @game = current_player.games.find(params[:game_id])
    @cryptic = @game.cryptic
    @game.update!(gave_up_at: Time.current, points: 0) if @game.en_curso?
    @mensaje = "Te has rendido"
    render "games/fracaso"
  end

  private
  def normalizar(texto)
    texto.to_s.strip.downcase.tr("áéíóú", "aeiou")
  end
  def require_player
    return if current_player.present?
    redirect_to new_player_path, alert: "Elegí un nombre de jugador antes de empezar a jugar."
  end
end
