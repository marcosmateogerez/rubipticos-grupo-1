Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  # Sitio público
  root "home#index"

  # Jugador (identidad sin cuenta mediante cookie firmada)
  resource :player, only: %i[show new create edit update destroy]
  delete "player/reset", to: "players#destroy", as: :reset_player

  # Mi racha e historial del jugador
  get "racha", to: "streaks#show", as: :racha

  # Tabla de posiciones pública
  get "posiciones", to: "leaderboards#index", as: :posiciones

  # Asistente de reglas (Chatbot guiado)
  resource :chatbot, only: [ :show ], controller: "chatbot" do
    post :restart
  end
  get "chatbot/:node_id", to: "chatbot#show", as: :chatbot_node

  # Páginas de error personalizadas
  match "/404", to: "errors#not_found", via: :all
  match "/422", to: "errors#unprocessable", via: :all
  match "/500", to: "errors#internal_server_error", via: :all

  # Backend de administración
  namespace :admin do
    root "dashboard#show"
    resources :statistics, only: [ :index ]
    resources :cryptics, only: [ :index ] do
      member do
        patch :activate
        patch :deactivate
      end
    end
    resources :sync_runs, only: [ :index, :show, :create ]
    resource :scoring, only: %i[edit update], controller: "scoring"
    resource :settings, only: %i[edit update]
    resources :users, only: %i[index new create edit update]
    resources :players, only: [ :index ] do
      member do
        patch :block
        patch :unblock
      end
      collection do
        post :reset_leaderboard
      end
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check

  # Mostrar el formulario para elegir dificultad
  get "/partidas", controller: "games", action: "new", as: :partidas

  # Recibir la dificultad elegida y arrancar la partida
  post "/partidas", controller: "games", action: "create"

  # Arrancar el críptico del día (doble puntaje)
  post "/partidas/diario", controller: "games", action: "diario", as: :partidas_diario

  # Recibir y validar el intento del jugador
  post "/partidas/intento", controller: "games", action: "validar_intento", as: :partidas_intento

  # Si alguien intenta entrar o recargar /partidas/intento por GET, lo mandamos a /partidas
  get "/partidas/intento", to: redirect("/partidas")

  # Rendirse y ver la solución
  post "/partidas/rendirse", controller: "games", action: "rendirse", as: :partidas_rendirse

  # Mostrar el formulario para ingresar el teléfono y compartir por WhatsApp
  get "/partidas/compartir", controller: "games", action: "compartir", as: :partidas_compartir

  # Procesar el teléfono ingresado y abrir WhatsApp con el mensaje
  post "/partidas/compartir", controller: "games", action: "enviar_whatsapp"

  # Pedir la siguiente pista (se registra en el servidor)
  post "/partidas/pista", controller: "games", action: "pista", as: :partidas_pista

  # Tocar "Jugar": recién ahí arranca el cronómetro
  post "/partidas/jugar", controller: "games", action: "play", as: :partidas_jugar
end
