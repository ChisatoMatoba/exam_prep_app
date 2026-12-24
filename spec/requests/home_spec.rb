require 'rails_helper'

RSpec.describe 'Home', type: :request do
  describe 'GET /' do
    context 'ログインしていない場合' do
      it 'ログインとユーザー登録のリンクが表示されること' do
        get root_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include('問題集アプリ', new_user_session_path, new_user_registration_path)
      end
    end

    context 'ログインしている場合' do
      let(:user) { create(:user) }

      it 'マイページのリンクが表示され、ユーザー登録のリンクは表示されないこと' do
        sign_in user
        get root_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include(user_path(user))
        expect(response.body).not_to include(new_user_registration_path)
      end
    end
  end

  describe 'GET /csv_upload_guidelines' do
    it 'CSVアップロードガイドラインが表示されること' do
      get csv_upload_guidelines_path
      expect(response).to have_http_status(:success)
      expect(response.body).to include('CSVアップロードガイドライン')
    end
  end
end
