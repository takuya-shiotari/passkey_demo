require "test_helper"

class PasskeySessionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as @user
    register_passkey
    @passkey = @user.passkeys.last
    sign_out
  end

  test "ログインオプションは allowCredentials を含まない（ユーザー名レス）" do
    json_post get_options_passkey_session_path

    assert_response :success
    body = response.parsed_body
    assert body["challenge"].present?
    assert_equal "required", body["userVerification"]
    assert_empty Array(body["allowCredentials"])
  end

  test "正しい署名ならログインでき、使用記録が更新される" do
    challenge = request_login_challenge
    assertion = fake_client.get(challenge: challenge, user_verified: true, user_handle: @user.webauthn_id)

    json_post passkey_session_path, { credential: assertion }

    assert_response :success
    assert_equal root_url, response.parsed_body["redirect_to"]
    assert cookies[:session_id].present?
    assert @passkey.reload.last_used_at.present?
  end

  test "ログイン前にアクセスしようとしたページへ戻す" do
    get passkeys_path
    challenge = request_login_challenge
    assertion = fake_client.get(challenge: challenge, user_verified: true)

    json_post passkey_session_path, { credential: assertion }

    assert_equal passkeys_url, response.parsed_body["redirect_to"]
  end

  test "登録されていない credential は拒否する" do
    challenge = request_login_challenge
    assertion = WebAuthn::FakeClient.new(WebauthnTestHelper::ORIGIN).tap { _1.create(user_verified: true) }
      .get(challenge: challenge, user_verified: true)

    json_post passkey_session_path, { credential: assertion }

    assert_login_rejected
  end

  test "別のオリジン（偽サイト）で作られた署名は拒否する" do
    challenge = request_login_challenge
    phishing_client = WebAuthn::FakeClient.new("http://examp1e.localhost", authenticator: fake_authenticator)
    assertion = phishing_client.get(challenge: challenge, user_verified: true, rp_id: "localhost")

    json_post passkey_session_path, { credential: assertion }

    assert_login_rejected
  end

  test "本人確認（UV）をしていない署名は拒否する" do
    challenge = request_login_challenge
    assertion = fake_client.get(challenge: challenge, user_verified: false)

    json_post passkey_session_path, { credential: assertion }

    assert_login_rejected
  end

  test "盗み見た署名を使い回しても拒否する" do
    challenge = request_login_challenge
    assertion = fake_client.get(challenge: challenge, user_verified: true)
    json_post passkey_session_path, { credential: assertion }
    assert_response :success
    sign_out

    request_login_challenge
    json_post passkey_session_path, { credential: assertion }

    assert_login_rejected
  end

  test "userHandle が持ち主と一致しなければ拒否する" do
    challenge = request_login_challenge
    assertion = fake_client.get(challenge: challenge, user_verified: true, user_handle: WebAuthn.generate_user_id)

    json_post passkey_session_path, { credential: assertion }

    assert_login_rejected
  end

  private
    def assert_login_rejected
      assert_response :unprocessable_content
      assert response.parsed_body["error"].present?
      assert cookies[:session_id].blank?
    end
end
