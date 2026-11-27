# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

cripticos_iniciales = [
  {
    source_id: "cr-001",
    statement: "La cama tejida esconde la infusión argentina",
    enumeration: "(4)",
    answer: "MATE",
    definitions: [ "la infusión argentina" ],
    indicators: [ "esconde" ],
    material: [ "cama tejida" ],
    kind: "oculta",
    difficulty: "facil",
    help: "Leé de corrido el final de una palabra y el principio de la siguiente.",
    explanation: "ca[MA TE]jida esconde MATE.",
    author: "Cátedra",
    origin: "catedra",
    active: true
  },
  {
    source_id: "cr-015",
    statement: "Ignorante, revuelto, es nacido en este país",
    enumeration: "(9)",
    answer: "ARGENTINO",
    definitions: [ "nacido en este país" ],
    indicators: [ "revuelto" ],
    material: [ "Ignorante" ],
    kind: "anagrama",
    difficulty: "medio",
    help: "Nueve letras para reordenar. El país es este.",
    explanation: "IGNORANTE revuelto da ARGENTINO.",
    author: "Cátedra",
    origin: "catedra",
    active: true
  },
  {
    source_id: "cr-029",
    statement: "Bocas desordenadas con el Este: la de la bruja",
    enumeration: "(6)",
    answer: "ESCOBA",
    definitions: [ "la de la bruja" ],
    indicators: [ "desordenadas", "con" ],
    material: [ "Bocas", "el Este" ],
    kind: "combinada",
    difficulty: "avanzado",
    help: "El Este vale E. Sumala a BOCAS y reordená todo.",
    explanation: "BOCAS + E (Este), desordenadas, dan ESCOBA.",
    author: "Cátedra",
    origin: "catedra",
    active: true
  }
]

cripticos_iniciales.each do |attrs|
  Cryptic.find_or_create_by!(source_id: attrs[:source_id]) do |cryptic|
    cryptic.assign_attributes(attrs)
  end
end

User.find_or_create_by!(email_address: "admin@rubipticos.test") do |user|
  user.password = "admin1234"
  user.role = "admin"
end

User.find_or_create_by!(email_address: "editor@rubipticos.test") do |user|
  user.password = "editor1234"
  user.role = "score_editor"
end

Cryptic.kinds.keys.each do |kind|
CrypticTypeScore.find_or_create_by!(kind: kind) { |score| score.points = 100 }
end

{ "facil" => 1, "medio" => 2, "avanzado" => 3 }.each do |difficulty, value|
  DifficultyMultiplier.find_or_create_by!(difficulty: difficulty) { |m| m.multiplier = value }
end

setting = GameSetting.current
setting.update!(welcome_text: "Bienvenido a Rubípticos, el juego de crípticos en español.") if setting.welcome_text.blank?
