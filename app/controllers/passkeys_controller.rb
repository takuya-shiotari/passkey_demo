# 資料 10枚目: パスキーの登録（ログイン済みの状態で行う）
class PasskeysController < ApplicationController
  include WebauthnCredentialHandling

  CHALLENGE_KEY = :passkey_registration_challenge

  def index
    @passkeys = Current.user.passkeys.order(:created_at)
  end

  # 資料 6枚目 ①②: challenge 等の作成オプションを返し、challenge を控えておく
  def create_options
    options = WebAuthn::Credential.options_for_create(
      user: { id: Current.user.ensure_webauthn_id!, name: Current.user.email_address },
      exclude: Current.user.passkeys.pluck(:credential_id),
      authenticator_selection: {
        resident_key: "required", require_resident_key: true, user_verification: "required"
      }
    )
    session[CHALLENGE_KEY] = options.challenge
    render json: options
  end

  # 資料 6枚目 ⑤: 控えた challenge と照合し、公開鍵と credential ID を保存する
  def create
    credential = WebAuthn::Credential.from_create(credential_params)
    credential.verify(consume_challenge!(CHALLENGE_KEY), user_verification: true)

    passkey = Current.user.passkeys.create!(
      credential_id: credential.id,
      public_key: credential.public_key,
      sign_count: credential.sign_count,
      name: passkey_name
    )
    render json: { id: passkey.id }, status: :created
  end

  def destroy
    Current.user.passkeys.find(params[:id]).destroy!
    redirect_to passkeys_path, notice: "パスキーを削除しました。", status: :see_other
  end

  private
    def passkey_name
      name = params[:name].to_s.strip.first(Passkey::NAME_MAX_LENGTH)
      name.presence || "パスキー #{Current.user.passkeys.count + 1}"
    end
end
