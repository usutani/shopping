# 買い物メモ

1人で使う買い物メモアプリ。品物の候補から今回買う分を選び、お店でチェックしていく。

設計は [DESIGN.md](DESIGN.md) を参照。

## ローカルで動かす

```bash
bin/setup
```

2回目以降は `bin/dev` で起動する。`http://localhost:3000` を開くと、最初にパスワードの設定画面が出る。

## テスト

```bash
bin/rails test
```

## スマートフォンから開発サーバーを確認する

PC とスマートフォンを同じ Tailscale ネットワークにつないでおく。

```bash
bin/dev
```

別のターミナルで次を実行し、表示された `https://<PC名>.<tailnet名>.ts.net` をスマートフォンで開く。

```bash
tailscale serve 3000
```

## 家の Linux PC で本番運用する

開発用とは別のディレクトリ（例：`/opt/shopping`）に置き、データを分ける。以下の例では `shopping` ユーザーで動かす。`sudo` の付いていないコマンドは `shopping` ユーザーで実行する。

### 初回の準備

```bash
git clone https://github.com/usutani/shopping.git /opt/shopping
```

```bash
cd /opt/shopping
```

```bash
bundle config set --local deployment true
```

```bash
bundle config set --local without "development test"
```

```bash
bundle install
```

秘密の値を作り、環境ファイル `/etc/shopping.env`（権限 600）に書く。

```bash
echo "SECRET_KEY_BASE=$(bin/rails secret)" | sudo tee /etc/shopping.env > /dev/null
```

```bash
sudo chmod 600 /etc/shopping.env
```

```bash
RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails assets:precompile
```

```bash
RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails db:prepare
```

### systemd に登録する

`/etc/systemd/system/shopping.service` を作る（`User` と `WorkingDirectory`、Ruby のパスは環境に合わせる）。

```ini
[Unit]
Description=Shopping (Rails)
After=network.target

[Service]
Type=simple
User=shopping
WorkingDirectory=/opt/shopping
Environment=RAILS_ENV=production
Environment=SOLID_QUEUE_IN_PUMA=true
Environment=PORT=3000
EnvironmentFile=/etc/shopping.env
ExecStart=/opt/shopping/bin/rails server -b 127.0.0.1
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload
```

```bash
sudo systemctl enable --now shopping
```

Tailscale で HTTPS にして公開する（tailnet 内の端末だけが開ける）。

```bash
sudo tailscale serve --bg 3000
```

### 更新する

```bash
cd /opt/shopping && git pull && bundle install
```

```bash
RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails assets:precompile
```

```bash
RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails db:prepare
```

```bash
sudo systemctl restart shopping
```

### バックアップ

毎日 4 時に `storage/backups/YYYY-MM-DD.sqlite3` が作られ、30 日分が残る。このファイルはそのままコピーしてよい。`storage/production.sqlite3` を動作中にコピーしてはいけない。

復元するときは、サービスを止めてからバックアップファイルを `storage/production.sqlite3` に上書きし、`storage/production.sqlite3-wal` と `storage/production.sqlite3-shm` があれば削除して起動する。

### パスワードを忘れたとき

```bash
cd /opt/shopping && RAILS_ENV=production SECRET_KEY_BASE=dummy bin/rails password:reset
```

次にアクセスしたときに、パスワードの設定画面が出る。品物などのデータは残る。
