# Passkey Demo

資料「パスキーとは何か？ × Rails」をもとにしたパスキー（WebAuthn）のサンプルです。
Rails 8.1 の認証ジェネレータと [webauthn gem](https://github.com/cedarcode/webauthn-ruby) を使っています。

## 起動

```sh
docker compose up -d db   # MySQL を起動する
bin/setup                 # 依存のインストールと DB 作成
bin/rails server          # http://localhost:3000
```

データベースは MySQL です。
ホストで `bin/rails` を動かすには、`mysql2` gem のビルドに、MySQL のクライアントライブラリ（`libmysqlclient`）が必要です。
接続先の既定値は、`compose.yaml` の `db` サービスに合わせてあります（`127.0.0.1:3306`、ユーザー `passkey_demo`）。

1. 「アカウントを作成」から、メールアドレスとパスワードで登録する
2. ログイン後の画面で「パスキーを作成」を押し、Touch ID などで本人確認する
3. ログアウトして、ログイン画面のメール欄（候補表示）か「パスキーでログイン」からログインする

`localhost` 以外で動かす場合は `APP_ORIGIN`（例: `https://example.com`）と `APP_RP_ID`（例: `example.com`）を設定します。
`rp_id` を変えると、それまでに登録したパスキーは使えなくなります。

## Docker で動かす

`Dockerfile` は、本番向けのイメージを作ります。Rails 8.1 の `rails new` が生成する構成に合わせています。
`compose.yaml` は、このイメージと MySQL をまとめて動かします。

```sh
cp .env.example .env   # SECRET_KEY_BASE を設定する（生成方法は .env.example に書いてあります）
docker compose up --build
```

- アプリは `http://localhost:3000` で開きます。ポートを変えるには、`.env` の `WEB_PORT` を設定します。このとき `APP_ORIGIN` は、`WEB_PORT` に合わせて自動で変わります
- 起動時に、`bin/rails db:prepare` が 4 つのデータベース（本体、cache、queue、cable）を作ります
- MySQL のデータは、volume（`mysql-data`）に残ります。消すときは `docker compose down -v` を実行します
- アプリ用のユーザーは、`passkey_demo_` で始まるデータベースだけを操作できます。root は、アプリには使いません
- 変数名にアプリ名（`PASSKEY_DEMO_DATABASE_*`）を付けているのは、ほかのプロジェクトの `DB_PASSWORD` などと衝突しないようにするためです。`compose` は、`.env` よりもシェルの環境変数を優先して使います
- `SECRET_KEY_BASE` の代わりに、`RAILS_MASTER_KEY`（`config/master.key` の値）を渡すこともできます
- `localhost` 以外で動かす場合は、`APP_ORIGIN` と `APP_RP_ID` も設定します
- 開発用のコンテナは、このイメージではなく devcontainer で用意する想定です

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
bin/rails test                     # ホストで実行する（docker compose up -d db が必要）
docker compose run --rm test       # コンテナの中で実行する
```

`WebAuthn::FakeClient` で認証器を再現し、偽オリジン・UV なし・challenge の使い回し・未登録の credential などが拒否されることを確かめています。
