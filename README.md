# 買い物メモ

1人で使う買い物メモアプリ。品物の候補から今回買う分を選び、お店でチェックしていく。

設計は [DESIGN.md](DESIGN.md) を参照。

## ローカルで動かす

```bash
bin/setup
```

2回目以降は `bin/dev` で起動する。`http://localhost:3100` を開くと、最初にパスワードの設定画面が出る。
既定のポートは、coffee-recipes（3000 / 3001）と同じ PC で同時に動かせるように 3100 にしている。変えるときは `PORT=3200 bin/dev` のように指定する。

## テスト

```bash
bin/rails test
```

## スマートフォンからの参照（Tailscale）

`bin/dev --tailscale` を使うと、tailnet 内に HTTPS で公開できる。

初回のみ、Tailscale 管理コンソールで Serve と HTTPS Certificates を有効にする。
`bin/dev --tailscale` の初回実行時に Serve が無効だと有効化用の URL が表示されるので、その URL から有効にしてもよい。
Linux では次のコマンドで `tailscale` の操作権限を付与する。

```bash
sudo tailscale set --operator=$USER
```

起動:

```bash
bin/dev --tailscale
```

`https://<マシン名>.<tailnet>.ts.net:43100/` が表示される（ポートは `4` ＋ `PORT`）。スマートフォンで Tailscale を接続して開き、
「ホーム画面に追加」でアイコン化しておくと便利。

`tailscale serve` が tailnet からの HTTPS を `localhost:3100` に転送する。Rails が受け付けるホスト名は、
`bin/dev` が `RAILS_DEVELOPMENT_HOSTS` に設定する。サーバーを停止すると公開設定も自動で解除される。
強制終了した場合は次で解除できる。

```bash
tailscale serve --https=43100 off
```

## 普段使い用の環境（本番モード）

開発中のコードやデータが普段使いに影響しないよう、普段使い用は開発用とは別のフォルダに置き、
本番モードで常駐させる。

- フォルダ: `~/Work/shopping-live`（`git worktree add --detach ~/Work/shopping-live master` などで作る）
- サービス: systemd のユーザーサービス `shopping`（ログイン時に起動）
- URL: `https://<マシン名>.<tailnet>.ts.net:43101/`（ポート 3101 を `bin/dev --tailscale` で公開）

### 初回の準備

普段使い用のフォルダで実行する。

```bash
cd ~/Work/shopping-live
```

```bash
bundle install
```

秘密の値を作り、環境ファイル `~/.config/shopping/env`（権限 600）に書く。

```bash
mkdir -p ~/.config/shopping && echo "SECRET_KEY_BASE=$(bin/rails secret)" > ~/.config/shopping/env && chmod 600 ~/.config/shopping/env
```

```bash
RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails assets:precompile
```

```bash
RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails db:prepare
```

### systemd に登録する

`~/.config/systemd/user/shopping.service`（Ruby を mise で入れている場合の例。rbenv などの場合は `ExecStart` を合わせる）:

```ini
[Unit]
Description=Shopping (daily use, production mode, served on the tailnet)
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
WorkingDirectory=%h/Work/shopping-live
Environment=RAILS_ENV=production
Environment=PORT=3101
Environment=SOLID_QUEUE_IN_PUMA=true
EnvironmentFile=%h/.config/shopping/env
ExecStart=/usr/bin/mise exec -- bin/dev --tailscale -b 127.0.0.1
Restart=on-failure
RestartSec=10

[Install]
WantedBy=default.target
```

本番モードの Puma は既定で `0.0.0.0` で待ち受けるため、`-b 127.0.0.1` で tailnet 経由のみに絞る。

```bash
systemctl --user daemon-reload
```

```bash
systemctl --user enable --now shopping
```

ログインしていなくても PC の起動時に動かしたい場合は、次も実行する。

```bash
sudo loginctl enable-linger $USER
```

### 更新する

```bash
cd ~/Work/shopping-live && git fetch && git checkout --detach origin/master && bundle install
```

```bash
RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails assets:precompile
```

```bash
RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails db:prepare
```

```bash
systemctl --user restart shopping
```

### バックアップ

毎日 4 時に `storage/backups/YYYY-MM-DD.sqlite3` が作られ、30 日分が残る。このファイルはそのままコピーしてよい。`storage/production.sqlite3` を動作中にコピーしてはいけない。

復元するときは、サービスを止めてからバックアップファイルを `storage/production.sqlite3` に上書きし、`storage/production.sqlite3-wal` と `storage/production.sqlite3-shm` があれば削除して起動する。

### パスワードを忘れたとき

```bash
cd ~/Work/shopping-live && RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails password:reset
```

次にアクセスしたときに、パスワードの設定画面が出る。品物などのデータは残る。
