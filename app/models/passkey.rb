class Passkey < ApplicationRecord
  NAME_MAX_LENGTH = 50

  belongs_to :user

  validates :credential_id, presence: true, uniqueness: true
  validates :public_key, presence: true
  validates :sign_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }

  def record_use!(sign_count:)
    update!(sign_count: sign_count, last_used_at: Time.current)
  end
end
