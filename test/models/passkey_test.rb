require "test_helper"

class PasskeyTest < ActiveSupport::TestCase
  setup { @passkey = users(:one).passkeys.build(credential_id: "cred", public_key: "pk", name: "端末") }

  test "必須項目がそろえば有効" do
    assert @passkey.valid?
  end

  test "credential_id は一意" do
    @passkey.save!
    duplicate = users(:two).passkeys.build(credential_id: "cred", public_key: "pk2", name: "別")
    refute duplicate.valid?
  end

  test "名前は長すぎてはいけない" do
    @passkey.name = "a" * (Passkey::NAME_MAX_LENGTH + 1)
    refute @passkey.valid?
  end

  test "record_use! で sign_count と最終使用日時を更新する" do
    @passkey.save!
    @passkey.record_use!(sign_count: 5)
    assert_equal 5, @passkey.reload.sign_count
    assert @passkey.last_used_at.present?
  end
end
