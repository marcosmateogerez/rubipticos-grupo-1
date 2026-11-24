User.find_or_create_by!(email_address: "admin@rubipticos.test") do |user|
  user.password = "admin1234"
  user.role = "admin"
end

User.find_or_create_by!(email_address: "editor@rubipticos.test") do |user|
  user.password = "editor1234"
  user.role = "score_editor"
end

CrypticTypeScore::KINDS.each do |kind|
  CrypticTypeScore.find_or_create_by!(kind: kind) { |score| score.points = 100 }
end

{ "facil" => 1, "medio" => 2, "avanzado" => 3 }.each do |difficulty, value|
  DifficultyMultiplier.find_or_create_by!(difficulty: difficulty) { |m| m.multiplier = value }
end

setting = GameSetting.current
setting.update!(welcome_text: "Bienvenido a Rubípticos, el juego de crípticos en español.") if setting.welcome_text.blank?
