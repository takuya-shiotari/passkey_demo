# Passkey Demo

資料「パスキーとは何か？ × Rails」をもとにしたパスキー（WebAuthn）のサンプルです。
Rails 8.1 の認証ジェネレータと [webauthn gem](https://github.com/cedarcode/webauthn-ruby) を使っています。

## 起動

```sh
bin/setup          # 依存のインストールと DB 作成
bin/rails server   # http://localhost:3000
```

1. 「アカウントを作成」から、メールアドレスとパスワードで登録する
2. ログイン後の画面で「パスキーを作成」を押し、Touch ID などで本人確認する
3. ログアウトして、ログイン画面のメール欄（候補表示）か「パスキーでログイン」からログインする

`localhost` 以外で動かす場合は `APP_ORIGIN`（例: `https://example.com`）と `APP_RP_ID`（例: `example.com`）を設定します。
`rp_id` を変えると、それまでに登録したパスキーは使えなくなります。

## 資料との対応

| 資料 | ファイル |
| --- | --- |
| 9枚目 セットアップとモデル | `config/initializers/webauthn.rb`, `db/migrate/*_create_passkeys.rb`, `app/models/` |
| 10枚目 登録コントローラ | `app/controllers/passkeys_controller.rb` |
| 11枚目 認証コントローラ | `app/controllers/passkey_sessions_controller.rb` |
| 12枚目 フロント | `app/javascript/lib/webauthn_client.js`, `app/javascript/controllers/passkey_*_controller.js` |
| 8枚目 サーバーが確かめる5つのこと | `test/controllers/passkey_sessions_controller_test.rb` |

資料のコードに加えた点:

- challenge は `session.delete` で取り出し、無ければ拒否する（使い回し防止）
- 検証失敗は 422 の JSON で返し、詳細はサーバーログにだけ出す
- ログイン時に `userHandle` が持ち主の `webauthn_id` と一致するか確認する
- パスキーでのログインにレートリミットをかける
- Conditional UI の待ち受けは、ボタンでログインするときに `AbortController` で止める

## テスト

```sh
bin/rails test
```

`WebAuthn::FakeClient` で認証器を再現し、偽オリジン・UV なし・challenge の使い回し・未登録の credential などが拒否されることを確かめています。
