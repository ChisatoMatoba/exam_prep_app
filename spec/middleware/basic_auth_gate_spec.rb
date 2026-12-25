require 'rails_helper'

RSpec.describe BasicAuthGate do
  let(:app) { ->(_env) { [200, {}, ['アプリの画面']] } }

  def status_for(user:, password:, credentials: nil)
    env = Rack::MockRequest.env_for('/')
    env['HTTP_AUTHORIZATION'] = "Basic #{Base64.strict_encode64(credentials)}" if credentials
    described_class.new(app, user: user, password: password).call(env).first
  end

  it '共通のIDとパスワードが正しければ通過できること' do
    expect(status_for(user: 'team', password: 'secret', credentials: 'team:secret')).to eq(200)
  end

  it '何も入力していなければ、入力を求めて拒否すること' do
    status, headers, body = described_class.new(app, user: 'team', password: 'secret').call(Rack::MockRequest.env_for('/'))
    expect(status).to eq(401)
    expect(headers['www-authenticate']).to start_with('Basic')
    expect(body.to_a.join).not_to include('アプリの画面')
  end

  it 'IDとパスワードのどちらかが違えば拒否すること' do
    ['team:wrong', 'wrong:secret', 'team:', ':secret', 'team'].each do |credentials|
      expect(status_for(user: 'team', password: 'secret', credentials: credentials)).not_to eq(200), "#{credentials} で通過できてしまいました"
    end
  end

  it 'IDとパスワードのどちらかが未設定なら、何を入力しても拒否すること' do
    [[nil, nil], ['', ''], ['team', nil], [nil, 'secret']].each do |user, password|
      expect(status_for(user: user, password: password, credentials: "#{user}:#{password}")).to eq(401)
    end
  end
end
