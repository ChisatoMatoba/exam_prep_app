require 'rails_helper'

RSpec.describe 'Authentications', type: :request do
  describe 'POST /users' do
    let(:user_params) { attributes_for(:user, name: '新規ユーザー').except(:role) }

    context '入力内容が正しい場合' do
      it '名前を含めて一般ユーザーとして登録され、ログイン状態になること' do
        expect { post user_registration_path, params: { user: user_params } }.to change(User, :count).by(1)

        user = User.find_by!(email: user_params[:email])
        expect(user.name).to eq('新規ユーザー')
        expect(user).to be_general

        get user_path(user)
        expect(response).to have_http_status(:success)
      end
    end

    context '役割を指定して登録しようとした場合' do
      it '役割は無視され、一般ユーザーとして登録されること' do
        post user_registration_path, params: { user: user_params.merge(role: 'owner') }
        expect(User.find_by!(email: user_params[:email])).to be_general
      end
    end

    context '入力内容に誤りがある場合' do
      it '登録されず、エラーメッセージが表示されること' do
        invalid_params = user_params.merge(name: '', password_confirmation: 'different_password')
        expect { post user_registration_path, params: { user: invalid_params } }.not_to change(User, :count)
        expect(response.body).to include('名前 が入力されていません', 'パスワード（確認用） の入力が一致しません')
      end

      it 'エラーが1件だけのときも、エラーメッセージが表示されること' do
        post user_registration_path, params: { user: user_params.merge(name: '') }
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include('1 件のエラーが発生したため', '名前 が入力されていません')
      end
    end
  end

  describe 'POST /users/sign_in' do
    let(:user) { create(:user, password: 'password1234', password_confirmation: 'password1234') }

    context 'パスワードが正しい場合' do
      it 'ログインできること' do
        post user_session_path, params: { user: { email: user.email, password: 'password1234' } }
        expect(response).to redirect_to(root_path)

        get categories_path
        expect(response).to have_http_status(:success)
      end
    end

    context 'パスワードが間違っている場合' do
      it 'ログインできないこと' do
        post user_session_path, params: { user: { email: user.email, password: 'wrong_password' } }

        get categories_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'パスワードを10回続けて間違えた場合' do
      before do
        10.times { post user_session_path, params: { user: { email: user.email, password: 'wrong_password' } } }
      end

      it '正しいパスワードでもログインできないこと' do
        post user_session_path, params: { user: { email: user.email, password: 'password1234' } }

        get categories_path
        expect(response).to redirect_to(new_user_session_path)
      end

      it '15分経つと、正しいパスワードでログインできること' do
        travel 16.minutes do
          post user_session_path, params: { user: { email: user.email, password: 'password1234' } }

          get categories_path
          expect(response).to have_http_status(:success)
        end
      end
    end
  end

  describe 'DELETE /users/sign_out' do
    it 'ログアウトすること' do
      sign_in create(:user)
      delete destroy_user_session_path

      get categories_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe 'ログインが必要なページ' do
    context 'ログインしていない場合' do
      let(:question) { create(:question) }

      it 'ログインページにリダイレクトされること' do
        paths = [
          categories_path,
          category_question_category_path(question.question_category.category, question.question_category),
          question_category_question_path(question.question_category, question),
          results_path,
          users_path
        ]

        paths.each do |path|
          get path
          expect(response).to redirect_to(new_user_session_path), "#{path} がログインページにリダイレクトされませんでした"
        end
      end
    end
  end
end
