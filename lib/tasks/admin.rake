namespace :admin do
  desc "Crea un usuario administrador. Uso: bin/rails admin:create EMAIL=admin@ejemplo.com PASSWORD=secreta123"
  task create: :environment do
    email = ENV.fetch("EMAIL", "")
    password = ENV.fetch("PASSWORD", "")

    if email.blank? || password.blank?
      abort "Faltan datos. Uso: bin/rails admin:create EMAIL=admin@ejemplo.com PASSWORD=secreta123"
    end

    user = User.new(email_address: email, password: password, role: "admin")
    if user.save
      puts "Administrador creado: #{user.email_address}"
    else
      abort "No se pudo crear el administrador: #{user.errors.full_messages.to_sentence}"
    end
  end
end
