Rails.application.routes.draw do
  # メール送信を使わないため、メールで再設定用リンクを送る画面（new, create）は公開しない
  devise_for :users, skip: :passwords, controllers: { registrations: 'registrations' }
  devise_scope :user do
    resource :password, only: %i[edit update], path: 'users/password', controller: 'devise/passwords', as: :user_password
  end

  root to: 'home#index'

  resources :categories, only: [:index, :new, :create, :destroy] do
    resources :question_categories, except: %i[index edit]
  end

  resources :question_categories, only: [] do
    delete :questions, to: 'questions#destroy_all' # 問題の全削除

    resources :questions, only: :show do
      resources :check_answers, only: :create # 回答チェック
      resource :memo, only: [:update, :destroy] # メモ機能

      member do
        get :next # 次の問題への遷移アクション
      end
    end

    resources :csv_imports, only: :create # CSVインポート

    post 'start_quiz', to: 'quiz#create', as: :start_quiz # クイズ開始アクション
  end

  resources :results, only: [:index, :show, :destroy] do
    collection do
      get :create_quiz, to: 'results#create_quiz_results' # クイズ結果登録アクション
    end

    member do
      post :retry_quiz, to: 'quiz#retry_incorrect' # 間違えた問題だけのクイズ開始アクション
    end
  end

  resources :users, only: [:index, :show, :edit, :update, :destroy] do
    resource :password_reset_link, only: :create # パスワード再設定用リンクの発行
  end
  get '/csv_upload_guidelines', to: 'home#csv_upload_guidelines'
end
