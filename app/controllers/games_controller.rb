class GamesController < ApplicationController
  allow_unauthenticated_access
  before_action :require_player
  def new
    render "games/new"
  end
  def create
    @difficulty = params[:difficulty]
    if @difficulty == "diario"
      @game = GameStarter.iniciar_diario(current_player)
      mensaje_vacio = "Ya completaste el críptico del día de hoy o no hay crípticos disponibles."
    else
      @game = GameStarter.iniciar(current_player, @difficulty)
      mensaje_vacio = "No hay crípticos disponibles para esa dificultad."
    end
    if @game.nil?
      @mensaje_vacio = mensaje_vacio
      render "games/new", status: :unprocessable_content
      return
    end
    render "games/ready"
  end
  def play
    @game = current_player.games.find(params[:game_id])
    unless @game.en_curso?
      redirect_to partidas_path, alert: "Esa partida ya finalizó."
      return
    end
    @game.update!(started_at: Time.current) unless @game.started?
    cargar_datos_partida
    render "games/show"
  end

    def validar_intento
    @game = current_player.games.find(params[:game_id])
    unless @game.en_curso? && @game.started?
      redirect_to partidas_path, alert: "Esa partida ya finalizó."
      return
    end

    result = AnswerChecker.call(@game, params[:answer])
    cargar_datos_partida

    case result.status
    when :solved
      @tiempo_transcurrido = result.elapsed_seconds
      @racha = result.streak
      @mejor_racha = result.best_streak
      @puntaje = result.points
      render "games/exito"
    when :out_of_attempts
      @mensaje = "Lo siento perdiste, no te quedan más intentos"
      render "games/fracaso"
    else
      @error_mensaje = "Respuesta incorrecta. ¡Probá de nuevo!"
      render "games/show"
    end
  end

  def rendirse
    @game = current_player.games.find(params[:game_id])
    @cryptic = @game.cryptic
    @game.update!(gave_up_at: Time.current, points: 0) if @game.en_curso?
    @mensaje = "Te has rendido"
    render "games/fracaso"
  end

  def pista
    @game = current_player.games.find(params[:game_id])
    unless @game.en_curso? && @game.started?
      redirect_to partidas_path, alert: "Esa partida no está en juego."
      return
    end
    @game.update!(hints_used: @game.hints_used + 1) if @game.hints_used < Game::MAX_HINTS
    cargar_datos_partida
    render "games/show"
  end

  def compartir
    @game = current_player.games.resueltas.find_by(id: params[:game_id])
    if @game.nil?
      redirect_to partidas_path, alert: "No se encontró una partida resuelta para compartir."
      return
    end
    @cryptic = @game.cryptic
    @mensaje_whatsapp = mensaje_para_whatsapp(@game)
  end
  def enviar_whatsapp
    @game = current_player.games.resueltas.find_by(id: params[:game_id])
    if @game.nil?
      redirect_to partidas_path, alert: "No se encontró una partida resuelta para compartir."
      return
    end
    telefono = params[:telefono].to_s.gsub(/\D/, "")
    if telefono.blank?
      @cryptic = @game.cryptic
      @mensaje_whatsapp = mensaje_para_whatsapp(@game)
      flash.now[:alert] = "Ingresá un número de teléfono válido (con código de país, ej: 5491112345678)."
      render "games/compartir", status: :unprocessable_entity
      return
    end
    texto = ERB::Util.url_encode(mensaje_para_whatsapp(@game))
    redirect_to "https://wa.me/#{telefono}?text=#{texto}", allow_other_host: true
  end

  private
  def mensaje_para_whatsapp(game)
    "Resolviste el críptico: «#{game.cryptic.statement}» — Puntaje obtenido: #{game.points} pts"
  end
  def cargar_datos_partida
    @cryptic = @game.cryptic
    @difficulty = @cryptic.difficulty
    @intentos_restantes = @game.intentos_restantes
    @tiempo_inicio = @game.started_at.to_i
    @pistas_usadas = @game.hints_used
  end
  def require_player
    return if current_player.present?
    redirect_to new_player_path, alert: "Elegí un nombre de jugador antes de empezar a jugar."
  end
end
