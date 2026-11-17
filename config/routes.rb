Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  resource :registration, only: %i[new create]

  # 資料 10枚目: パスキー登録
  resources :passkeys, only: %i[index create destroy] do
    post :create_options, on: :collection
  end

  # 資料 11枚目: パスキーでログイン
  resource :passkey_session, only: :create do
    post :get_options
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "passkeys#index"
end
