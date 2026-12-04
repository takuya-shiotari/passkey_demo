#!/bin/bash
# MySQL コンテナの初回起動時にだけ実行される。
# アプリ用ユーザーに、passkey_demo_ で始まるデータベースの権限を与える。
# 対象は、本番の 4 つ（本体、cache、queue、cable）と、テストの並列実行で作られる passkey_demo_test-N である。
# root は、アプリには使わない。
set -euo pipefail

mysql -uroot -p"${MYSQL_ROOT_PASSWORD}" <<SQL
GRANT ALL PRIVILEGES ON \`passkey\_demo\_%\`.* TO '${MYSQL_USER}'@'%';
SQL
