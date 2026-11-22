User.find_or_create_by!(email_address: "admin@rubipticos.test") do |user|
  user.password = "admin1234"
  user.role = "admin"
end

User.find_or_create_by!(email_address: "editor@rubipticos.test") do |user|
  user.password = "editor1234"
  user.role = "score_editor"
end
