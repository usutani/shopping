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
  resource  :shopping, only: :show
  resource  :restart,  only: :create

  resource :session,   only: %i[ new create destroy ]
  resource :first_run, only: %i[ show create ]

  get "up" => "rails/health#show", as: :rails_health_check
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
end
