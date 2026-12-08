Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check
  # Defines the root path route ("/")
  root "pages#home"
  get "/books", to: "books#index"
  get "/movies", to: "movies#index"
  resources :books
  resources :movies
end
