Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  post   "auth/register", to: "auth#register"
  post   "auth/login",    to: "auth#login"
  post   "auth/refresh",  to: "auth#refresh"
  delete "auth/logout",   to: "auth#logout"

  resources :orders, only: %i[index show create] do
    member do
      patch  :update_status
      delete :cancel
    end
  end

  scope :driver do
    post   "go_online",  to: "driver#go_online"
    post   "go_offline", to: "driver#go_offline"
    patch  "heartbeat",  to: "driver#heartbeat"
  end

  post "/locations",       to: "locations#create"
  get  "/drivers/nearby",  to: "drivers#nearby"

  mount ActionCable.server => "/cable"
end
