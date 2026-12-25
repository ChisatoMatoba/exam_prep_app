require 'rails_helper'

RSpec.describe User, type: :model do
  before { ENV['ALLOWED_EMAIL_DOMAIN'] = '@example.com' }
  after { ENV['ALLOWED_EMAIL_DOMAIN'] = nil }

  describe 'バリデーション' do
    it 'name, email, encrypted_password, roleがあれば有効であること' do
      user = build(:user)
      expect(user).to be_valid
    end

    it 'nameがなければ無効であること' do
      user = build(:user, name: nil)
      expect(user.valid?).to eq(false)
      expect(user.errors.full_messages).to include('名前 が入力されていません')
    end

    it 'emailがなければ無効であること' do
      user = build(:user, email: nil)
      expect(user.valid?).to eq(false)
      expect(user.errors.full_messages).to include('Eメール が入力されていません')
    end

    it 'passwordがなければ無効であること' do
      user = build(:user, password: nil)
      expect(user.valid?).to eq(false)
      expect(user.errors.full_messages).to include('パスワード が入力されていません')
    end

    it 'passwordとpassword_confirmationが一致しなければ無効であること' do
      user = build(:user, password: 'abcabcab', password_confirmation: 'abcabcabc')
      expect(user.valid?).to eq(false)
      expect(user.errors.full_messages).to include('パスワード（確認用） の入力が一致しません')
    end

    it 'roleがなければ無効であること' do
      user = build(:user, role: nil)
      expect(user.valid?).to eq(false)
      expect(user.errors.full_messages).to include('役割 が入力されていません')
    end

    it 'emailが会社メールでなければ無効であること' do
      user = build(:user, email: 'abc@abc.com')
      expect(user.valid?).to eq(false)
      expect(user.errors.full_messages).to include('Eメール は会社メールである必要があります')
    end

    it 'ALLOWED_EMAIL_DOMAINが未設定または空なら、どのemailでも無効であること' do
      [nil, ''].each do |domain|
        ENV['ALLOWED_EMAIL_DOMAIN'] = domain
        user = build(:user, email: 'abc@example.com')
        expect(user.valid?).to eq(false)
        expect(user.errors.full_messages).to include('Eメール は会社メールである必要があります')
      end
    end

    it 'passwordが12文字未満なら無効であること' do
      user = build(:user, password: 'a' * 11, password_confirmation: 'a' * 11)
      expect(user.valid?).to eq(false)
      expect(user.errors.full_messages).to include('パスワード は12文字以上に設定して下さい')
    end
  end

  describe 'オーナーが1人以上いること' do
    let!(:owner) { create(:user, :owner) }

    context 'オーナーが1人だけの場合' do
      it '役割を変更できないこと' do
        expect(owner.update(role: :general)).to eq(false)
        expect(owner.errors.full_messages).to eq(['オーナーは1人以上必要です'])
        expect(owner.reload).to be_owner
      end

      it '削除できず、成績とメモも残ること' do
        create(:quiz_result, user: owner)
        create(:memo, user: owner)

        expect(owner.destroy).to eq(false)
        expect(owner.errors.full_messages).to eq(['オーナーは1人以上必要です'])
        expect(User.exists?(owner.id)).to eq(true)
        expect([owner.quiz_results.count, owner.memos.count]).to eq([1, 1])
      end

      it '役割以外は変更できること' do
        expect(owner.update(name: '新しい名前')).to eq(true)
      end
    end

    context 'ほかにもオーナーがいる場合' do
      before { create(:user, :owner) }

      it '役割を変更できること' do
        expect(owner.update(role: :general)).to eq(true)
      end

      it '削除できること' do
        expect { owner.destroy }.to change(User, :count).by(-1)
      end
    end

    it 'オーナー以外は、役割の変更も削除もできること' do
      user = create(:user)
      expect(user.update(role: :admin)).to eq(true)
      expect { user.destroy }.to change(User, :count).by(-1)
    end
  end
end
