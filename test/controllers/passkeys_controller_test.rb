require "test_helper"

class PasskeysControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as @user
  end

  test "未ログインでは登録オプションを取得できない" do
    sign_out
    json_post create_options_passkeys_path
    assert_redirected_to new_session_path
  end

  test "登録オプションに challenge・rp・ランダムな user.id が含まれる" do
    json_post create_options_passkeys_path

    assert_response :success
    body = response.parsed_body
    assert body["challenge"].present?
    assert_equal "localhost", body.dig("rp", "id")
    assert_equal @user.reload.webauthn_id, body.dig("user", "id")
    assert_equal "required", body.dig("authenticatorSelection", "residentKey")
    assert_equal true, body.dig("authenticatorSelection", "requireResidentKey")
    assert_equal "required", body.dig("authenticatorSelection", "userVerification")
  end

  test "登録済みのパスキーは excludeCredentials に入る" do
    credential = register_passkey

    json_post create_options_passkeys_path

    assert_equal [ credential["id"] ], response.parsed_body["excludeCredentials"].map { _1["id"] }
  end

  test "正しい credential を送るとパスキーが保存される" do
    assert_difference -> { @user.passkeys.count }, 1 do
      register_passkey(name: "テスト端末")
    end

    assert_response :created
    passkey = @user.passkeys.last
    assert_equal "テスト端末", passkey.name
    assert passkey.public_key.present?
  end

  test "名前を省略すると連番の名前が付く" do
    register_passkey
    assert_equal "パスキー 1", @user.passkeys.last.name
  end

  test "本人確認（UV）をしていない credential は拒否する" do
    assert_no_difference -> { Passkey.count } do
      register_passkey(user_verified: false)
    end
    assert_response :unprocessable_content
  end

  test "控えた challenge と違う challenge で作られた credential は拒否する" do
    json_post create_options_passkeys_path
    credential = fake_client.create(challenge: WebAuthn.generate_user_id, user_verified: true)

    assert_no_difference -> { Passkey.count } do
      json_post passkeys_path, { credential: credential }
    end
    assert_response :unprocessable_content
  end

  test "challenge を発行していなければ拒否する" do
    credential = fake_client.create(user_verified: true)

    json_post passkeys_path, { credential: credential }

    assert_response :unprocessable_content
  end

  test "同じ challenge は二度使えない" do
    credential = register_passkey
    assert_response :created

    json_post passkeys_path, { credential: credential }

    assert_response :unprocessable_content
  end

  test "credential が無いリクエストは 400" do
    json_post passkeys_path, { foo: "bar" }
    assert_response :bad_request
  end

  test "自分のパスキーを削除できる" do
    register_passkey
    passkey = @user.passkeys.last

    assert_difference -> { Passkey.count }, -1 do
      delete passkey_path(passkey)
    end
    assert_redirected_to passkeys_path
  end

  test "他人のパスキーは削除できない" do
    other = users(:two).passkeys.create!(credential_id: "other", public_key: "pk", name: "他人")

    assert_no_difference -> { Passkey.count } do
      delete passkey_path(other)
    end
    assert_response :not_found
  end

  test "一覧ページを表示できる" do
    register_passkey(name: "一覧の端末")

    get passkeys_path

    assert_response :success
    assert_select "li strong", "一覧の端末"
  end
end
