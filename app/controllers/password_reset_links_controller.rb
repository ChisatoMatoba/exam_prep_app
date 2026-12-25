# メール送信を使わないため、ownerが再設定用リンクを発行して本人に渡す
class PasswordResetLinksController < ApplicationController
  before_action :authenticate_user!
  before_action :require_owner

  def create
    @user = User.find(params[:user_id])
    @reset_url = edit_user_password_url(reset_password_token: @user.issue_reset_password_token)
    no_store # リンクを知っていれば再設定できるため、ブラウザに残さない
  end
end
