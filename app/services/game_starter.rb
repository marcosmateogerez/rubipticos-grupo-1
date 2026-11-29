class GameStarter
  def self.iniciar(player, difficulty)
    # 1. Si el jugador ya tiene una partida abierta en esta dificultad, la retomamos
    partida_abierta = player.games.en_curso
                            .joins(:cryptic)
                            .find_by(cryptics: { difficulty: difficulty })
    return partida_abierta if partida_abierta.present?
    # 2. Si no tiene partida abierta, buscamos un críptico activo al azar que no haya jugado
    jugados_ids = player.games.select(:cryptic_id)
    cryptic = Cryptic.active
                     .by_difficulty(difficulty)
                     .where.not(id: jugados_ids)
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
end
