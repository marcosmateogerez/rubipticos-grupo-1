# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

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

# Catálogo de crípticos: se carga con el mismo sincronizador que usa el admin
run = CrypticSynchronizer.call
puts "Sincronización de crípticos: #{run.status} (versión #{run.version || '-'})"
puts "  creados: #{run.created_count}, actualizados: #{run.updated_count}, " \
     "desactivados: #{run.deactivated_count}, rechazados: #{run.rejected_count}"
run.error_details.each { |e| puts "  - #{e['id'] || 'error'}: #{e['reason']}" }
