class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :lockable

  has_many :quiz_results, dependent: :destroy
  has_many :memos, dependent: :destroy

  validates :name,                presence: true
  validates :email,               presence: true
  validates :encrypted_password,  presence: true
  validates :role,                presence: true

  validate :validate_email_domain
  validate :keep_at_least_one_owner, on: :update, if: :will_save_change_to_role?

  enum :role, { general: 0, admin: 1, owner: 2 }

  # 成績やメモが先に削除されないよう、関連データの削除より前に確認する
  before_destroy :prevent_destroying_last_owner, prepend: true

  # パスワードを忘れて何度も間違えた人が、再設定後すぐにログインできるようにする
  before_update :clear_login_lock, if: :will_save_change_to_encrypted_password?

  def admin_or_owner?
    admin? || owner?
  end

  # 再設定用リンクに使うトークンを発行する（DBにはハッシュ化した値だけが保存される）
  def issue_reset_password_token = set_reset_password_token

  private

  def clear_login_lock
    self.locked_at = nil
    self.failed_attempts = 0
  end

  # ownerが0人になると、画面からは誰もownerに戻せなくなる
  def keep_at_least_one_owner
    errors.add(:base, 'オーナーは1人以上必要です') if last_owner?
  end

  def prevent_destroying_last_owner
    return unless last_owner?

    keep_at_least_one_owner
    throw :abort
  end

  def last_owner? = role_in_database == 'owner' && User.owner.excluding(self).none?

  def validate_email_domain
    return if email.blank?

    allowed_domain = ENV['ALLOWED_EMAIL_DOMAIN']
    # 設定を忘れたときに誰でも登録できる状態にならないよう、未設定なら無効とする
    return if allowed_domain.present? && email.end_with?(allowed_domain)

    errors.add(:email, 'は会社メールである必要があります')
  end
end
