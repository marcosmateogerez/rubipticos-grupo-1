Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token

  # Sitio público (descomentar al crear los controladores)
  # root "games#new"

  # Backend de administración
  namespace :admin do
    # root "cryptics#index"
  end

  get "up" => "rails/health#show", as: :rails_health_check
end