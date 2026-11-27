class GamesController < ApplicationController
  def new
    render "games/new"
  end
  def create
    @difficulty = params[:difficulty]
    # Al crear la partida, buscamos por dificultad
    @cryptic = buscar_por_dificultad(@difficulty)
    @intentos_restantes = 5
    @tiempo_inicio = Time.current.to_i # Guarda el timestamp actual en segundos
    @pistas_usadas = 0 # Arranca en 0
    render "games/show"
  end

  def validar_intento
    @cryptic = buscar_por_id(params[:cryptic_id])
    @difficulty = @cryptic[:dificultad]
    @intentos_restantes = params[:intentos_restantes].to_i
    @tiempo_inicio =params[:tiempo_inicio].to_i # Mantenemos el tiempo original
    @pistas_usadas = params[:pistas_usadas].to_i
    respuesta_usuario = params[:answer]
    if normalizar(respuesta_usuario) == normalizar(@cryptic[:respuesta])
      # Calculamos el tiempo total transcurrido en segundos
      @tiempo_transcurrido = Time.current.to_i - @tiempo_inicio

      @racha = 1 # Por ahora asumimos 1 día de racha para probar

      # Calculamos el puntaje con nuestro nuevo servicio
      @puntaje = ScoreCalculator.calcular(
        @cryptic,
        @difficulty,
        @tiempo_transcurrido,
        @pistas_usadas,
        @racha
      )

      render "games/exito"
    else
      # Restamos un intento
      @intentos_restantes -= 1
      # Si ya no le quedan intentos, mostramos la pantalla de fracaso
      if @intentos_restantes <= 0
        @mensaje = "Lo siento perdiste, no te quedan más intentos"
        render "games/fracaso"
      else
        @error_mensaje = "Respuesta incorrecta. ¡Probá de nuevo!"
        render "games/show"
      end
    end
  end

  def calcular_puntaje
  end

  def rendirse
    @cryptic = buscar_por_id(params[:cryptic_id])
    @mensaje = "Te has rendido"
    render "games/fracaso"
  end

  private
  def normalizar(texto)
    texto.to_s.strip.downcase.tr("áéíóú", "aeiou")
  end
  # Busca un críptico según su ID (ej: "cr-001")
  def buscar_por_id(id)
    todos_los_cripticos.find { |c| c[:id] == id } || todos_los_cripticos.first
  end
  # Busca un críptico según su dificultad ("facil", "medio", "avanzado")
  def buscar_por_dificultad(dificultad)
    todos_los_cripticos.find { |c| c[:dificultad] == dificultad } || todos_los_cripticos.first
  end
  # Catálogo en memoria con los 3 crípticos de prueba
  def todos_los_cripticos
    [
      {
        id: "cr-001",
        enunciado: "La cama tejida esconde la infusión argentina",
        enumeracion: "(4)",
        respuesta: "MATE",
        definiciones: [ "la infusión argentina" ],
        indicadores: [ "esconde" ],
        material: [ "cama tejida" ],
        tipo: "oculta",
        dificultad: "facil",
        ayuda: "Leé de corrido el final de una palabra y el principio de la siguiente.",
        explicacion: "ca[MA TE]jida esconde MATE.",
        autor: "Cátedra"
      },
      {
        id: "cr-015",
        enunciado: "Ignorante, revuelto, es nacido en este país",
        enumeracion: "(9)",
        respuesta: "ARGENTINO",
        definiciones: [ "nacido en este país" ],
        indicadores: [ "revuelto" ],
        material: [ "Ignorante" ],
        tipo: "anagrama",
        dificultad: "medio",
        ayuda: "Nueve letras para reordenar. El país es este.",
        explicacion: "IGNORANTE revuelto da ARGENTINO.",
        autor: "Cátedra"
      },
      {
        id: "cr-029",
        enunciado: "Bocas desordenadas con el Este: la de la bruja",
        enumeracion: "(6)",
        respuesta: "ESCOBA",
        definiciones: [ "la de la bruja" ],
        indicadores: [ "desordenadas", "con" ],
        material: [ "Bocas", "el Este" ],
        tipo: "combinada",
        dificultad: "avanzado",
        ayuda: "El Este vale E. Sumala a BOCAS y reordená todo.",
        explicacion: "BOCAS + E (Este), desordenadas, dan ESCOBA.",
        autor: "Cátedra"
      }
    ]
  end
end
