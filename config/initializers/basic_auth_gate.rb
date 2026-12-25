require_relative '../../lib/middleware/basic_auth_gate'

user = ENV['BASIC_AUTH_USER']
password = ENV['BASIC_AUTH_PASSWORD']

# 本番では必ず有効にする（未設定なら全員を拒否する）。開発では、設定したときだけ有効にする
# テストでは、.env に設定があっても有効にしない（BasicAuthGate 単体でテストする）
if Rails.env.production? || (Rails.env.development? && (user.present? || password.present?))
  # 静的ファイルも対象にするため、ActionDispatch::Static より手前に置く
  Rails.application.config.middleware.insert_before ActionDispatch::Static, BasicAuthGate, user: user, password: password
end
