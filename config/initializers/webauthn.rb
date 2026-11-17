# 資料 9枚目: WebAuthn の設定
#   allowed_origins: 受け付けるページの URL（ログイン時に origin と照合）
#   rp_id:           鍵が紐づくドメイン。変えると全パスキーが無効になる
WebAuthn.configure do |config|
  config.allowed_origins = [ ENV.fetch("APP_ORIGIN", "http://localhost:3000") ]
  config.rp_name = "Passkey Demo"
  config.rp_id = ENV.fetch("APP_RP_ID", "localhost")
end
