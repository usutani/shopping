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
本番モードで常駐させる。

- フォルダ: `~/Work/shopping-live`（`git worktree add --detach ~/Work/shopping-live master` で作る）
- DB: `~/.local/share/shopping/production.sqlite3`（`DATABASE_PATH` で指定。worktree を作り直しても残る）
- バックアップ: `~/.local/share/shopping/backups/`（毎日の `YYYY-MM-DD.sqlite3` を30日分、更新前の `production-*.sqlite3` を最新10件）
- サービス: systemd のユーザーサービス `shopping`（ログイン時に起動）
- URL: `https://<マシン名>.<tailnet>.ts.net:43101/`（ポート 3101 を `bin/dev --tailscale` で公開）

### 初回の準備

開発用フォルダで実行する。worktree の作成、gem のインストール、アセットのビルド、DB の用意、
systemd のユーザーサービス `shopping` の登録と起動、起動確認（`/up`）までを行う。
何度実行してもよく、用意できている部分は飛ばす。

```bash
bin/setup-live
```

Ruby を mise で入れている前提で、mise が見つからなければ何も変更せずに止まる。

sudo が必要な設定と Tailscale の管理コンソールでの設定は、最後に表示される手順に従って手で行う。

### 更新する

master にコミットした変更を普段使いに反映するには、開発用フォルダで次を実行する。
DB のバックアップ、master への切り替え、gem のインストール、マイグレーション、アセットのビルド、
サービスの再起動と起動確認（`/up`）までを行う（coffee-recipes の `bin/update-live` と同じ。品物は普段使いの画面で
登録するデータなので、シードは投入しない）。

```bash
bin/update-live
```

状態とログは `systemctl --user status shopping`、`journalctl --user -u shopping -f` で確認する。

### バックアップ

`~/.local/share/shopping/backups/` に次の2種類が作られる。どちらもそのままコピーしてよい。
`production.sqlite3` を動作中にコピーしてはいけない。

- `YYYY-MM-DD.sqlite3`：毎日 4 時にアプリが作る。30 日分が残る。
- `production-YYYYMMDD-HHMMSS.sqlite3`：`bin/update-live` が更新の前に作る。最新 10 件が残る。

復元するときは、サービスを止めてからバックアップファイルを `production.sqlite3` に上書きし、
`production.sqlite3-wal` と `production.sqlite3-shm` があれば削除して起動する。

### 開発用の DB に取り込む

普段使いのデータを開発用の DB に取り込むには、開発サーバーを止めて開発用フォルダで次を実行する。
本番の DB とバックアップの一覧から選ぶ。今の開発用の DB は `storage/` に退避される。

```bash
bin/pull-live
```

### アクセスの制御

パスワード認証はない。tailnet に参加している端末だけが開ける（`bin/dev --tailscale` は tailnet 内だけに公開する
`tailscale serve` を使い、Funnel は使わない）。tailnet にほかの人の端末を参加させる場合は、Tailscale の ACL で
この PC へのアクセスを制限する。スマートフォンを紛失したときは、Tailscale の管理画面からその端末を外す。

## ライセンス

MIT License。[LICENSE](LICENSE) を参照してください。
