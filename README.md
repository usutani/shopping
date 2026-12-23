# 買い物メモ

1人で使う買い物メモアプリ。品物の候補から今回買う分を選び、お店でチェックしていく。

設計は [DESIGN.md](DESIGN.md) を参照。

## ローカルで動かす

```bash
bin/setup
```

2回目以降は `bin/dev` で起動する。`http://localhost:3100` を開く。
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
本番モードで常駐させる。更新、tailnet への公開、バックアップは [genkan](https://github.com/usutani/genkan) で行う。

- フォルダ: `~/Work/shopping-live`（`git worktree add --detach ~/Work/shopping-live master` で作る）
- DB: `~/.local/share/shopping/production.sqlite3`（`DATABASE_PATH` で指定。worktree を作り直しても残る）
- バックアップ: `~/.local/share/shopping/backups/`（毎日の `YYYY-MM-DD.sqlite3` を30日分、更新前の `production-*.sqlite3` を最新10件）
- サービス: systemd のユーザーサービス `shopping`（ログイン時に起動）
- URL: `https://<マシン名>.<tailnet>.ts.net:43101/`（ポート 3101 を genkan が公開）

### 初回の準備

Ruby を mise で入れ、genkan を導入済みで、「スマートフォンからの参照（Tailscale）」の初回の設定が済んでいる前提。
genkan への追加は、必ずサービスを作ったあとに行う。先に追加すると genkan の標準手順で用意され、
DB の場所（`shopping-live/storage/`）とポート（7201〜）がこの README と変わってしまう。

1. 開発用フォルダで worktree を作り、`config/master.key` をコピーする。

```bash
git worktree add --detach ~/Work/shopping-live master
cp -p config/master.key ~/Work/shopping-live/config/
```

2. gem のインストール、アセットのビルド、DB の用意を本番モードで行う。

```bash
cd ~/Work/shopping-live
export RAILS_ENV=production DATABASE_PATH=~/.local/share/shopping/production.sqlite3
mkdir -p ~/.local/share/shopping ~/.config/systemd/user
bundle install
bin/rails assets:precompile
bin/rails db:prepare
unset RAILS_ENV DATABASE_PATH
```

3. サービスのファイル `~/.config/systemd/user/shopping.service` を次の内容で作る。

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
Environment=DATABASE_PATH=%h/.local/share/shopping/production.sqlite3
ExecStart=/usr/bin/mise exec -- bin/dev -b 127.0.0.1
SuccessExitStatus=143
Restart=on-failure
RestartSec=10

[Install]
WantedBy=default.target
```

本番モードの Puma は既定で `0.0.0.0` で待ち受けるため、`-b 127.0.0.1` で tailnet 経由だけに絞る。

4. サービスを有効にして起動し、応答を確かめる（起動直後は数秒待つ）。

```bash
systemctl --user daemon-reload
systemctl --user enable --now shopping
curl -f http://127.0.0.1:3101/up
```

5. genkan の「管理」→「追加」で買い物メモを追加する。今のサービスがそのまま載る。
6. 買い物メモの「設定」で「genkan で公開する」を押し、スマートフォンから上の URL を開いて確かめる。
   このサービスは自分では公開しないので、押すまで tailnet からは開けない。

以前の `bin/setup-live` で作ったサービス（`ExecStart` に `--tailscale` がある）から移るときは、5 と 6 の「genkan で公開する」を
済ませてから、`ExecStart` の `--tailscale` を外し、`systemctl --user daemon-reload` と `systemctl --user restart shopping` を実行する。

### 更新する

master にコミットした変更を普段使いに反映するには、genkan の「管理」で買い物メモの「更新」を押す。
DB のバックアップ、master への切り替え、gem のインストール、アセットのビルド、マイグレーション、
サービスの再起動と起動確認（`/up`）までを行う。品物は普段使いの画面で登録するデータなので、シードは投入しない。

状態とログは genkan か、`systemctl --user status shopping`、`journalctl --user -u shopping -f` で確認する。

### バックアップ

`~/.local/share/shopping/backups/` に次の3種類が作られる。どちらもそのままコピーしてよい。
`production.sqlite3` を動作中にコピーしてはいけない。

- `YYYY-MM-DD.sqlite3`：毎日、アプリ（4 時）と genkan（4 時 20 分）が同じ名前で作る。30 日分が残る。
- `production-YYYYMMDD-HHMMSS.sqlite3`：genkan が更新の前に作る。最新 10 件が残る。
- `manual-YYYYMMDD-HHMMSS.sqlite3`：genkan の「今すぐバックアップ」で作る。最新 10 件が残る。

復元するときは、サービスを止めてからバックアップファイルを `production.sqlite3` に上書きし、
`production.sqlite3-wal` と `production.sqlite3-shm` があれば削除して起動する。

### 普段使いのデータで開発する

開発サーバーを止め、genkan の「データを開発用にコピー」で、今のデータかバックアップを選ぶ。
今の開発用の DB は `storage/` に残る。

### アクセスの制御

パスワード認証はない。tailnet に参加している端末だけが開ける（genkan も `bin/dev --tailscale` も、tailnet 内だけに公開する
`tailscale serve` を使い、Funnel は使わない）。tailnet にほかの人の端末を参加させる場合は、Tailscale の ACL で
この PC へのアクセスを制限する。スマートフォンを紛失したときは、Tailscale の管理画面からその端末を外す。

## ライセンス

MIT License。[LICENSE](LICENSE) を参照してください。
