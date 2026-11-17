Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  # Sitio público
  root "home#index"

  # Jugador (identidad sin cuenta mediante cookie firmada)
  resource :player, only: %i[show new create edit update destroy]
  delete "player/reset", to: "players#destroy", as: :reset_player

  # Asistente de reglas (Chatbot guiado)
  resource :chatbot, only: [:show], controller: "chatbot" do
    post :restart
  end
  get "chatbot/:node_id", to: "chatbot#show", as: :chatbot_node

  # Páginas de error personalizadas
  match "/404", to: "errors#not_found", via: :all
  match "/422", to: "errors#unprocessable", via: :all
  match "/500", to: "errors#internal_server_error", via: :all

  # Backend de administración
  namespace :admin do
    # root "cryptics#index"
    resources :statistics, only: [:index]
  end

  get "up" => "rails/health#show", as: :rails_health_check
end