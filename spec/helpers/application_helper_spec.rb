require 'rails_helper'

RSpec.describe ApplicationHelper, type: :helper do
  describe '#format_session_timestamp(timestamp)' do
    it 'UTCのタイムスタンプを日本時間の日時に変換すること' do
      expect(helper.format_session_timestamp(20_250_601_153_045)).to eq('2025-06-02 00:30:45')
    end

    it '日時として解釈できない値の場合、Invalid dateを返すこと' do
      expect(helper.format_session_timestamp('abc')).to eq('Invalid date')
    end
  end

  describe '#role_color(role)' do
    it '役割に応じた背景色のクラスを返すこと' do
      expect(helper.role_color('owner')).to eq('bg-warning')
      expect(helper.role_color('admin')).to eq('bg-warning bg-opacity-25')
      expect(helper.role_color('general')).to eq('')
    end
  end
end
