Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]

  resources :packages, only: %i[index show new create edit update] do
    member { patch :mark_returned }
    collection { patch :bulk_update }
  end
  resources :people, only: %i[index edit update]
  resource :people_import, only: %i[new create]
  resource :route_sheet, only: %i[new show create]

  resources :users, only: %i[index new create edit update]
  resources :routes, only: %i[index new create edit update destroy]
  resources :stops, only: %i[index new create edit update]
  resources :couriers, only: %i[index new create edit update]

  get "up" => "rails/health#show", as: :rails_health_check
  root "packages#index"
end
