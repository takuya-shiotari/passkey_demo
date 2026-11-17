require "webauthn/fake_client"

module WebauthnTestHelper
  ORIGIN = "http://localhost:3000"

  # 端末（認証器）。同じ認証器を別オリジンのクライアントから使う、といった再現に使う
  def fake_authenticator
    @fake_authenticator ||= WebAuthn::FakeAuthenticator.new
  end

  def fake_client
    @fake_client ||= WebAuthn::FakeClient.new(ORIGIN, authenticator: fake_authenticator)
  end

  def json_post(path, params = {})
    post path, params: params, as: :json
  end

  # 登録オプションを取得し、FakeClient が作った credential を送る（資料 6枚目 ①〜⑤）
  def register_passkey(user_verified: true, name: nil)
    json_post create_options_passkeys_path
    challenge = response.parsed_body.fetch("challenge")
    credential = fake_client.create(challenge: challenge, user_verified: user_verified)
    json_post passkeys_path, { credential: credential, name: name }.compact
    credential
  end

  def request_login_challenge
    json_post get_options_passkey_session_path
    response.parsed_body.fetch("challenge")
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include WebauthnTestHelper
end
