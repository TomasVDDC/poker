Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  resources :users
  get "pages/home"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  resources :clubs do
    get "records/:record" => "records#show", as: :record
    resources :players
    resources :games do
      resources :player_sessions
      resource :pokernow_import, only: %i[new create]
    end
  end


  # Unauthenticated routes
  get "clubs/shared/:share_token" => "clubs#shared"
  get "clubs/shared/:share_token/games/:id" => "games#shared"
  get "clubs/shared/:share_token/players/:id" => "players#shared"
  get "clubs/shared/:share_token/records/:record" => "records#shared"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "pages#home"
end
