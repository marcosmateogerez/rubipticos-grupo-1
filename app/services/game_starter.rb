class GameStarter
  def self.iniciar(player, difficulty)
    # 1. Si el jugador ya tiene una partida abierta en esta dificultad, la retomamos
    partida_abierta = player.games.en_curso
                            .joins(:cryptic)
                            .find_by(cryptics: { difficulty: difficulty })
    return partida_abierta if partida_abierta.present?
    # 2. Si no tiene partida abierta, buscamos un críptico activo al azar que no haya jugado
    cryptic = Cryptic.active
                     .by_difficulty(difficulty)
                     .not_played_by(player)
                     .order("RANDOM()")
                     .first
    # 3. Si ya jugó todos los de esta dificultad, devolvemos nil
    return nil if cryptic.nil?
    # 4. Creamos y devolvemos la nueva partida
    player.games.create!(
      cryptic: cryptic,
      started_at: Time.current
    )
  end
    def self.criptico_del_dia
    total = Cryptic.active.count
    return nil if total.zero?
    hoy = Time.current.in_time_zone("America/Argentina/Buenos_Aires").to_date
    indice = hoy.jd % total
    Cryptic.active.order(:id).offset(indice).first
  end
  def self.iniciar_diario(player)
    # 1. Buscamos cuál es el críptico de hoy
    cryptic = criptico_del_dia
    return nil if cryptic.nil?
    # 2. Verificamos si el jugador ya tiene una partida con este críptico
    partida_existente = player.games.find_by(cryptic: cryptic)
    if partida_existente.present?
      return partida_existente if partida_existente.en_curso?
      return nil
    end
    # 3. Creamos la partida marcada como diaria (daily: true)
    player.games.create!(
      cryptic: cryptic,
      started_at: Time.current,
      daily: true
    )
  end
end
