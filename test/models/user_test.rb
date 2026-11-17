require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "ensure_webauthn_id! は一度だけ採番し、以後は同じ値を返す" do
    user = users(:one)
    assert_nil user.webauthn_id

    first = user.ensure_webauthn_id!

    assert first.present?
    assert_equal first, user.reload.ensure_webauthn_id!
  end

  test "webauthn_id はユーザーごとに異なる" do
    refute_equal users(:one).ensure_webauthn_id!, users(:two).ensure_webauthn_id!
  end
end
