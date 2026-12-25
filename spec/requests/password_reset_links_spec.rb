require 'rails_helper'

RSpec.describe 'PasswordResetLinks', type: :request do
  let(:owner_user) { create(:user, :owner) }
  let(:user) { create(:user) }

  # ownerとしてリンクを発行し、ログアウトした状態にする
  def issue_reset_path
    sign_in owner_user
    post user_password_reset_link_path(user)
    url = Capybara.string(response.body).find('#reset_url').value
    sign_out owner_user
    URI(url).request_uri
  end

  def reset_password(path, password)
    get path
    token = Capybara.string(response.body).find('#user_reset_password_token', visible: false).value
    put user_password_path, params: { user: { reset_password_token: token, password: password, password_confirmation: password } }
  end

  describe 'POST /users/:user_id/password_reset_link' do
    it 'ownerはリンクを発行でき、本人が再設定するまで今のパスワードは変わらないこと' do
      sign_in owner_user
      post user_password_reset_link_path(user)
      expect(response).to have_http_status(:success)
      expect(response.body).to include('/users/password/edit?reset_password_token=')
      expect(response.headers['Cache-Control']).to include('no-store')
      expect(user.reload.valid_password?('password1234')).to eq(true)
    end

    it 'owner以外は、自分の分も含めて発行できないこと' do
      [create(:user, :admin), user].each do |not_owner|
        sign_in not_owner
        post user_password_reset_link_path(user)
        expect(response).to redirect_to(root_path)
      end
      expect(user.reload.reset_password_token).to be_nil
    end

    it 'ログインしていなければ発行できないこと' do
      post user_password_reset_link_path(user)
      expect(response).to redirect_to(new_user_session_path)
      expect(user.reload.reset_password_token).to be_nil
    end
  end

  describe 'リンクからの再設定' do
    it '本人が新しいパスワードを設定でき、ログイン状態になること' do
      reset_password(issue_reset_path, 'new_password1234')
      expect(user.reload.valid_password?('new_password1234')).to eq(true)

      get user_path(user)
      expect(response).to have_http_status(:success)
    end

    it '連続失敗でロックされていても、再設定すればすぐにログインできること' do
      path = issue_reset_path
      user.reload.lock_access!
      reset_password(path, 'new_password1234')

      get user_path(user)
      expect(response).to have_http_status(:success)
      expect(user.reload.access_locked?).to eq(false)
    end

    it '12文字未満のパスワードには変更できないこと' do
      reset_password(issue_reset_path, 'a' * 11)
      expect(response.body).to include('パスワード は12文字以上に設定して下さい')
      expect(user.reload.valid_password?('password1234')).to eq(true)
    end

    it '一度使ったリンクは使えないこと' do
      path = issue_reset_path
      reset_password(path, 'new_password1234')
      delete destroy_user_session_path

      reset_password(path, 'another_password1234')
      expect(response.body).to include('再設定用リンク は使えません')
      expect(user.reload.valid_password?('new_password1234')).to eq(true)
    end

    it '6時間を過ぎたリンクは使えないこと' do
      path = issue_reset_path
      travel(7.hours) { reset_password(path, 'new_password1234') }
      expect(response.body).to include('再設定用リンク の有効期限が切れています')
      expect(user.reload.valid_password?('password1234')).to eq(true)
    end

    it '発行し直すと、前のリンクは使えないこと' do
      old_path = issue_reset_path
      issue_reset_path
      reset_password(old_path, 'new_password1234')
      expect(user.reload.valid_password?('password1234')).to eq(true)
    end
  end

  it 'メールで再設定用リンクを送る画面は公開されていないこと' do
    get '/users/password/new'
    expect(response).to have_http_status(:not_found)
    expect { post '/users/password', params: { user: { email: user.email } } }.not_to(change { ActionMailer::Base.deliveries.count })
    expect(response).to have_http_status(:not_found)
  end
end
