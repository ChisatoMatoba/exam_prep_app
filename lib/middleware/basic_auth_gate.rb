# アプリ全体の手前に置く、全員共通のID・パスワードの確認（Basic認証）
# 通過するまでは、ログイン画面や静的ファイルも含めて何も表示しない
class BasicAuthGate < Rack::Auth::Basic
  # 入力画面に表示されることがあるため、アプリ名などは含めない
  REALM = 'Restricted'.freeze

  def initialize(app, user:, password:)
    super(app, REALM) do |input_user, input_password|
      # 設定を忘れたときに素通しにならないよう、どちらかが空なら全員を拒否する
      user.present? && password.present? && match?(input_user, user) & match?(input_password, password)
    end
  end

  private

  # 処理時間の差から正解を推測されないように比較する
  def match?(input, expected) = ActiveSupport::SecurityUtils.secure_compare(input, expected)
end
