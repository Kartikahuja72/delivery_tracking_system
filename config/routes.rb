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
end
