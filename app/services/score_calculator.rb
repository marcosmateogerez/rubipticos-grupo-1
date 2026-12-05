class ScoreCalculator
  # Método principal que recibe los 5 parámetros + si es críptico del día
  def self.calcular(criptico, dificultad, tiempo, pistas_usadas, racha, daily: false)
    # 1. Base por dificultad
    base = calcular_base(dificultad, criptico.kind)
    # 2. Factor de tiempo (con piso de 0.25)
    factor_tiempo = calcular_factor_tiempo(dificultad, tiempo)
    # 3. Factor de pistas (resta 0.20 por cada pista)
    factor_pistas = 1.0 - (0.20 * pistas_usadas)
    # 4. Factor de racha (suma 0.05 por día, hasta un máximo de 1.5)
    factor_racha = [ 1.0 + (0.05 * racha), 1.5 ].min
    # Fórmula total: base * tiempo * pistas * racha
    puntos = (base * factor_tiempo * factor_pistas * factor_racha).round
    # La consigna dice: mínimo 10 puntos al resolver
    puntos_finales = [ puntos, 10 ].max
    # Si es el críptico del día, duplica el puntaje
    daily ? puntos_finales * 2 : puntos_finales
  end
  private

  # Puntos de cada tipo de críptico, configurados en el panel (Puntajes)
  def self.puntos_por_tipo(tipo)
    CrypticTypeScore.points_for(tipo)
  end

  def self.multiplicador(dificultad)
    DifficultyMultiplier.value_for(dificultad)
  end

  # Base = puntos del tipo × multiplicador de la dificultad
  def self.calcular_base(dificultad, tipo)
    puntos_por_tipo(tipo) * multiplicador(dificultad)
  end

  def self.calcular_factor_tiempo(dificultad, tiempo)
    referencia = case dificultad
    when "facil" then 60.0
    when "medio" then 180.0
    when "avanzado" then 300.0
    else 60.0
    end
    # Si resolvió dentro del tiempo, no pierde nada
    return 1.0 if tiempo <= referencia
    # Si tardó más, calculamos la proporción
    factor = referencia / tiempo
    # El factor nunca baja de 0.25
    [ factor, 0.25 ].max
  end
end
