# 資料 11枚目: パスキーでのログイン（ユーザー名レス）
class PasskeySessionsController < ApplicationController
  include WebauthnCredentialHandling

  CHALLENGE_KEY = :passkey_authentication_challenge

  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { render json: { error: "しばらくしてからお試しください。" }, status: :too_many_requests }

  # 資料 7枚目 ①②: allow_credentials を渡さない＝どのユーザーのパスキーでもよい
  def get_options
    options = WebAuthn::Credential.options_for_get(user_verification: "required")
    session[CHALLENGE_KEY] = options.challenge
    render json: options
  end

  # 資料 7枚目 ⑤ / 8枚目の 5 つの確認
  def create
    credential = WebAuthn::Credential.from_get(credential_params)
    challenge = consume_challenge!(CHALLENGE_KEY)

    # 1. 誰の鍵？ credential ID から公開鍵と持ち主を探す
    passkey = Passkey.includes(:user).find_by(credential_id: credential.id)
    raise VerificationFailed, "unknown credential" unless passkey
    verify_user_handle!(credential, passkey.user)

    # 2〜5. 署名・challenge・origin・UV フラグを検証
    credential.verify(challenge,
      public_key: passkey.public_key,
      sign_count: passkey.sign_count,
      user_verification: true)

    passkey.record_use!(sign_count: credential.sign_count)
    start_new_session_for passkey.user
    render json: { redirect_to: after_authentication_url }
  end

  private
    # 認証器が返す userHandle は登録時の user.id。持ち主と食い違えば拒否する
    def verify_user_handle!(credential, user)
      return if credential.user_handle.blank?
      return if ActiveSupport::SecurityUtils.secure_compare(credential.user_handle, user.webauthn_id.to_s)

      raise VerificationFailed, "user handle mismatch"
    end
end
