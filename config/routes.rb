Rails.application.routes.draw do
  root "items#index"

  resources :items, only: %i[ create edit update destroy ] do
    scope module: :items do
      resource :pick,     only: %i[ create destroy ]
      resource :purchase, only: %i[ create destroy ]
      resource :position, only: :update
    end
  end
  resources :groups,  only: :create
  resource  :shopping, only: :show do
    scope module: :shoppings do
      resource :purchase, only: :create
    end
  end
  resource  :restart,  only: :create
  resources :purchases, only: :index

  get "up" => "rails/health#show", as: :rails_health_check
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
end
