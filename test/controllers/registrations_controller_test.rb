require "test_helper"

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test "アカウント作成画面を表示できる" do
    get new_registration_path
    assert_response :success
  end

  test "アカウントを作るとログインしてパスキー画面へ進む" do
    assert_difference -> { User.count }, 1 do
      post registration_path, params: { user: { email_address: "new@example.com", password: "password123", password_confirmation: "password123" } }
    end
    assert_redirected_to passkeys_path
    assert cookies[:session_id].present?
  end

  test "不正な入力ではアカウントを作らない" do
    assert_no_difference -> { User.count } do
      post registration_path, params: { user: { email_address: "one@example.com", password: "short", password_confirmation: "short" } }
    end
    assert_response :unprocessable_content
  end
end
