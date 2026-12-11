Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  resources :users, only: %i[new create]
  resources :books do
    post :import, on: :collection
  end
  resources :movies do
    post :import, on: :collection
  end
  get "up" => "rails/health#show", as: :rails_health_check
  # Defines the root path route ("/")
  root "pages#home"
end
