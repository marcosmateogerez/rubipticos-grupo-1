Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  # Sitio público
  root "home#index"

  # Páginas de error personalizadas
  match "/404", to: "errors#not_found", via: :all
  match "/422", to: "errors#unprocessable", via: :all
  match "/500", to: "errors#internal_server_error", via: :all

  # Backend de administración
  namespace :admin do
    # root "cryptics#index"
  end

  get "up" => "rails/health#show", as: :rails_health_check
end