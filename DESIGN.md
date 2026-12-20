# 買い物メモ 設計書

37signals の Campfire / Writebook / Fizzy を参考に、Rails-way で作る買い物メモアプリ。家の Linux PC で本番モードで動かし、Tailscale 経由で使う。

## 1. 要件

- 品物（買い物の候補）の一覧を表示する。品物の項目は名前のみ。
- 品物は追加・編集・削除できる。
- 品物の並び順を変更できる。
- 品物はグループ化できる。グループ名は持たず、グループ間のスペースで区別する。
- 候補の一覧から今回の買い物分を選ぶ。1日に1回程度使い、2回使う日もある。
- 買い物中に「買った」チェックを付けられる。
- PC とスマートフォンに対応する。
- 利用者は自分1人。
- 画面は日本語のみ。
- オンラインでの利用を前提とする（オフライン対応はしない）。

## 2. 品物の状態

| 状態 | 意味 | 表現 |
|---|---|---|
| 未選択 | 候補のみ | `Pick` なし |
| 選択 | 今回買う | `Pick` あり、`purchased_at` が空 |
| 購入済み | 買い物中にチェックした | `Pick` あり、`purchased_at` あり |

## 3. 画面とモード

### 準備モード（家で使う）
- 候補をすべて、グループごとに表示する。グループの間は余白で区切る。
- 品物をタップすると選ぶ／外すが切り替わる。
- 選んだ品物には背景色とチェック印を付ける。選んでいない品物は通常表示（グレー表示はしない）。
- 品物の追加・編集・削除ができる。編集はその場で行う（Turbo Frame）。
- 新しく追加した品物は一覧の最後（最後のグループの末尾）に入る。

### 買い物モード（お店で使う）
- 選んだ品物だけを表示する。未選択の品物は表示しない。
- タップすると購入済みのチェックが付く／外れる。購入済みにはチェック印と取り消し線を付ける。

### 新しい買い物を始める
- ボタンで手動で始める。
- すべての `Pick` の `purchased_at` を空にして準備モードに戻る。
- 選択は前回のまま引き継ぐ。表示された前回の選択をオン・オフして今回分を決める。
- 過去の買い物の記録は持たない（記録を見る画面も作らない）。

### 並べ替えとグループ分け
- PC：ドラッグ＆ドロップで並べ替える。
  - 品物をほかのグループへドラッグすると、そのグループへ移る。
  - グループの間の空いた場所へドラッグすると、新しいグループができる。
  - 品物がなくなったグループは自動で削除する。
- スマートフォン：並べ替えとグループ分けは行わない（ドラッグ用の取っ手を表示しない）。

## 4. モデル

```
User     (password_digest)                       # 1件のみ
Session  (user_id, user_agent, ip_address)       # ログインした端末ごと
Group    (position)                              # 名前なし
Item     (name, group_id, position)              # 候補
Pick     (item_id [unique], purchased_at)        # 選択／購入済み
```

- `Group has_many :items, -> { order(:position) }`。中の品物がなくなったら削除する。
- `Item belongs_to :group`、`has_one :pick, dependent: :destroy`。
- 状態は Fizzy の Closure と同じ考え方で、フラグではなくレコード（`Pick`）で表す。
  - `item.pick!` / `item.unpick!` / `item.picked?`（`item.pick` は関連の読み出しに使うため、操作は `!` 付きにする）
  - `item.purchase!` / `item.unpurchase!` / `item.purchased?`
  - `Pick.restart_all`：すべての `purchased_at` を空にする
- 並び順は concern（`Positioned` など）にまとめる。

## 5. 認証

Rails 8 の認証ジェネレーター（`bin/rails generate authentication`）をもとに、パスワードのみの方式にする。

- 最初の起動時（`User` が0件のとき）にパスワード設定画面を表示する。設定後はそのままログイン状態にする。
- ログイン画面はパスワードの入力欄のみ。
- パスワードは `has_secure_password`（bcrypt）で保存する。
- ログイン状態は署名付きの永続 Cookie と `Session` レコードで保持する。端末ごとに最初の1回だけログインすればよい。
- `rate_limit` でログインの試行回数を制限する（例：3分間に10回）。
- ログイン画面と最初のパスワード設定画面以外は、すべてログインが必要。
- メール送信は使わない。パスワードを忘れた場合はサーバーで次のコマンドを実行する。`User` と `Session` を削除し、次のアクセスで最初のパスワード設定画面に戻る。品物などのデータは残る。
  ```bash
  RAILS_ENV=production bin/rails password:reset
  ```
- 複数人での利用、および `Account` によるマルチテナントは採用しない（必要になった時点で検討する）。

## 6. ルーティング

```ruby
root "items#index"                                   # 準備モード

resources :items, only: %i[ create edit update destroy ] do
  scope module: :items do
    resource :pick,     only: %i[ create destroy ]   # 選ぶ／外す
    resource :purchase, only: %i[ create destroy ]   # 買った／取り消し
    resource :position, only: :update                # 並べ替え（group_id と position を受け取る）
  end
end
resources :groups,  only: :create                    # 空いた場所へのドロップで新しいグループを作り、品物を移す
resource  :shopping, only: :show                     # 買い物モード
resource  :restart,  only: :create                   # 新しい買い物を始める

resource  :session,   only: %i[ new create destroy ]
resource  :first_run, only: %i[ show create ]
```

## 7. 技術スタック

- Rails 8、Ruby 最新安定版
- SQLite、Solid Cache / Solid Queue / Solid Cable（Redis などの外部サービスは使わない）
- Hotwire（Turbo + Stimulus）、importmap、Propshaft（Node.js のビルドなし）
- 並べ替えは Stimulus と HTML 標準のドラッグ＆ドロップで実装する（ライブラリは追加しない）
- CSS はフレームワークを使わない素の CSS。スマートフォンを基準に PC へ広げる。ダークモードに対応する。
  - 書き方は coffee-recipes に揃える：BEM（`block__element--modifier`）で命名し、ネストは使わずフラットに書く。ファイルは `application.css` 1つで、`/* ===… */` の区切りコメントでセクションに分け、レスポンシブは末尾の Responsive セクションにまとめる。
  - 共通のブロック名とCSS変数名も揃える（`button` / `flash` / `empty-state` / `form-input` / `form-errors`、`--color-text-muted` / `--color-accent-soft` / `--color-on-accent` / `--radius-md` など）。
  - 状態はBEMのmodifierで表す（`item--picked` / `item--purchased` / `mode-switch__link--current` など）。
- PWA の manifest を用意し、スマートフォンのホーム画面に追加できるようにする。

## 8. 運用（家の Linux PC）

### 構成
- 家の Linux PC で、本番モード（`RAILS_ENV=production`）の Rails（Puma）を動かす。Docker は使わない。
- 普段使い用は開発用とは別のフォルダ（`~/Work/shopping-live`、git worktree）に置く。
- 本番 DB は worktree の外（`~/.local/share/shopping/production.sqlite3`）に置き、`DATABASE_PATH` で指定する。worktree を作り直しても残る（coffee-recipes と同じ）。
- 更新は開発用フォルダで `bin/update-live` を実行する（coffee-recipes と同じ流れ）。DB のバックアップ → master への切り替え → gem・マイグレーション・アセット → サービスの再起動 → `/up` で起動確認。シードは投入しない（品物は普段使いの画面で登録するデータのため）。
- systemd のユーザーサービスとして登録し、`bin/dev --tailscale -b 127.0.0.1`（`PORT=3101`）で起動する。
- Solid Queue は Puma の中で動かす（`SOLID_QUEUE_IN_PUMA=true`）。
- `tailscale serve` で HTTPS にし、Tailscale につながった端末（PC・スマートフォン）からだけ開けるようにする。インターネットには公開しない。
  - `bin/dev --tailscale` が `tailscale serve --https=4<PORT>` を設定し、終了時に解除する（coffee-recipes の `bin/dev` と同じ仕組み）。URL は `https://<マシン名>.<tailnet>.ts.net:43101/`。
  - Puma は localhost で待ち受ける。
  - Rails は `config.assume_ssl = true` / `config.force_ssl = true` のまま動かす。
  - `config/environments/production.rb` で `*.ts.net` のホスト名を許可する。`".ts.net"` の書き方では1階層のサブドメインしか許可されず、`<PC名>.<tailnet名>.ts.net` が拒否されるため、正規表現 `/(?:[a-z0-9-]+\.)+ts\.net/i` で指定する。
- 死活監視は `/up`。

### 秘密情報
- coffee-recipes と同じく Rails の credentials を使う。
  - 本番の `secret_key_base` は `config/credentials.yml.enc` に入れる（Git にコミットする）。
  - 復号の鍵 `config/master.key` は Git に入れない。利用者が自分の PC で `bin/rails credentials:edit` を実行して作り、普段使い用のフォルダへ手でコピーする。
  - 鍵をなくした場合は credentials を作り直す。ログイン中の端末がログアウトされるだけで、品物のデータは消えない。
- 開発・テストでは master.key は不要。Rails が `tmp/local_secret.txt` を自動生成して使うので、`git clone` して `bin/setup` するだけで動く。

### バックアップ
- 本番の SQLite は WAL モードで動くため、動作中に 本番 DB（`production.sqlite3`） をそのままコピーしない（直近の変更が抜けたり、壊れたファイルになったりする）。
- アプリが毎日自動でバックアップを作る。
  - Solid Queue の定期実行（`config/recurring.yml`）で毎日1回、`BackupJob` が `VACUUM INTO` を実行し、DB と同じフォルダの `backups/YYYY-MM-DD.sqlite3` を作る（普段使いでは `~/.local/share/shopping/backups/`）。
  - 30日分を残し、古いものは削除する（日付の名前のファイルだけを対象にする）。
  - 作られたファイルは完成済みのコピーなので、好きな場所（外付けディスク、別のマシンなど）へそのままコピーしてよい。
- `bin/update-live` も更新の前に `sqlite3 .backup` で `backups/production-YYYYMMDD-HHMMSS.sqlite3` を作り、最新10件を残す。
- 対象は本体のデータベース（`production.sqlite3`）のみ。cache / queue / cable のデータベースは消えても困らないので対象外。
- 復元：アプリを止め、バックアップファイルを 本番 DB（`production.sqlite3`）に上書きコピーし、`-wal` と `-shm` があれば削除して起動する。

## 9. ローカル開発とスマートフォンでの確認

- `bin/dev` で開発サーバーを起動する。既定のポートは 3100（coffee-recipes の 3000 / 3001 と同じ PC で同時に動かせるように）。
- スマートフォンからは `bin/dev --tailscale` で確認する（coffee-recipes の `bin/dev --tailscale` と同じもの）。
  - `tailscale serve --bg --https=4<PORT> localhost:<PORT>` で tailnet 内に HTTPS で公開し、`https://<マシン名>.<tailnet>.ts.net:43100/` を表示する。
  - 自分のホスト名を `RAILS_DEVELOPMENT_HOSTS` に入れて Rails を起動するので、`development.rb` にホストの設定は書かない。
  - サーバーを止めると公開設定を解除する。
- ポートの割り当て：開発 3100 → 43100、普段使い 3101 → 43101。

## 10. 実装の順番

1. `rails new`（`--skip-docker --skip-kamal --skip-thruster --skip-jbuilder --skip-action-mailer --skip-action-mailbox --skip-action-text --skip-active-storage`）で雛形を作る（credentials は後で利用者が自分の PC で作る）
2. 最初の起動時のパスワード設定とログイン、`password:reset` タスク
3. 品物の追加・編集・削除（Turbo Frame でその場で編集）
4. 選択と購入済み、準備モード／買い物モード、「新しい買い物を始める」
5. PC での並べ替えとグループ分け（ドラッグ＆ドロップ）
6. 画面の仕上げ（スマートフォンと PC の両対応、ダークモード、PWA）
7. 運用の準備（systemd のユニットファイルの例、バックアップ）

## 11. やらないこと

- オフライン対応（問題が起きたら別途対応する）
- 過去の買い物の記録と、それを見る画面
- 複数人での利用、マルチテナント
- スマートフォンでの並べ替え
- 多言語対応
- ONCE での運用、Docker でのデプロイ（Dockerfile・Kamal は作らない）
- インターネットへの公開（Tailscale 経由でのみ使う）
