# 買い物メモ 設計書

37signals の Campfire / Writebook / Fizzy を参考に、Rails-way で作る買い物メモアプリ。家の Linux PC で本番モードで動かし、Tailscale 経由で使う。

## 1. 要件

- 品物（買い物の候補）の一覧を表示する。品物の項目は名前のみ。
- 品物は追加・編集・削除できる。
- 品物の並び順を変更できる。
- 品物はグループ化できる。グループ名は持たず、グループ間のスペースで区別する。
- 候補の一覧から今回の買い物分を選ぶ。1日に1回程度使い、2回使う日もある。
- 買い物中に「買った」チェックを付けられる。
- 買った品物の履歴を残し、あとから見られる。
- PC とスマートフォンに対応する。
- 利用者は自分1人。
- Tailscale の tailnet に参加している自分の端末からだけ使う（ログインは不要。5章を参照）。
- 画面は日本語のみ。
- オンラインでの利用を前提とする（オフライン対応はしない）。

## 2. 品物の状態

| 状態 | 意味 | 表現 |
|---|---|---|
| 未選択 | 候補のみ | `Pick` なし |
| 選択 | 今回買う | `Pick` あり、`Purchase` なし |
| 購入済み | 買い物中にチェックした | `Pick` あり、それを指す `Purchase` あり |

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
- チェックを付けると履歴に残り、外すと履歴からも消える（押し間違いの取り消し）。

### 買い物を終える
- ボタンで手動で終える。購入済みの品物があるときだけ、確認ダイアログを出す。
- 画面を開いた後に別の画面でチェックが付いていたら、終えずに買い物の画面を表示し直す。
- すべての `Purchase` を `Pick` から切り離して準備モードに戻る。購入済みのチェックは外れ、履歴は残る。
- 選択は前回のまま引き継ぐ。表示された前回の選択をオン・オフして今回分を決める。

### 通信と表示の更新
- 開いたままの画面に戻ったときと、通信が戻ったときと、別の端末で削除された品物の編集欄を開こうとしたときに、表示を最新にする。入力中・編集中の文字は残す。取得できなければ今の表示のままにする。
- 並べ替えを保存できたら、画面の一覧を保存した内容に合わせてから、表示を最新にする。送信中や画面の移動中は、その操作を優先し、終わって同じ画面が表示されてから最新にする。
- 通信が切れていて操作を送れなかったときは、メッセージを出す（送り直しはしない）。並べ替えを保存できなかったときは、品物を元の場所に戻す。

### 履歴
- 買った品物を新しい順に、日ごとに分けて表示する。同じ日の2回の買い物を見分けられるように時刻も出す。
- 品物の名前は買ったときのもの。あとで品物を外しても、名前を変えても、削除しても、履歴は変わらない。
- 見るだけの画面で、編集や削除はできない。

### 並べ替えとグループ分け
- PC：ドラッグ＆ドロップで並べ替える。
  - 品物をほかのグループへドラッグすると、そのグループへ移る。
  - グループの間の空いた場所へドラッグすると、新しいグループができる。
  - 品物がなくなったグループは自動で削除する。
- スマートフォン：並べ替えとグループ分けは行わない（ドラッグ用の取っ手を表示しない）。

## 4. モデル

```
Group    (position)                              # 名前なし
Item     (name, group_id, position)              # 候補
Pick     (item_id [unique])                      # 選択
Purchase (pick_id [unique, null 可], item_name)  # 購入済み／履歴（created_at が買った日時）
```

- `Group has_many :items, -> { order(:position) }`。中の品物がなくなったら削除する。
- `Item belongs_to :group`、`has_one :pick, dependent: :destroy`。
- `Pick has_one :purchase, dependent: :nullify`。`Purchase` は「買った」という事実を表し、`pick_id` がある間は今回の買い物のチェックを兼ねる。
- 状態は Fizzy の Closure と同じ考え方で、フラグではなくレコード（`Pick` / `Purchase`）で表す。
  - `item.pick!` / `item.unpick!` / `item.picked?`（`item.pick` は関連の読み出しに使うため、操作は `!` 付きにする）
  - `item.purchase!` / `item.unpurchase!` / `item.purchased?`
  - `Pick.restart_all`：すべての `Purchase` の `pick_id` を空にする
- 並び順は concern（`Positioned` など）にまとめる。

## 5. 認証

パスワード認証は持たない（coffee-recipes と同じ）。アクセスの制御は Tailscale の tailnet に任せる。

- 運用環境の Puma は `127.0.0.1` で待ち受け、外からは `tailscale serve`（tailnet 内だけに公開）を通してしか届かない。Funnel（インターネットへの公開）は使わない。
- 扱うデータは買い物リストだけで、見られたり書き換えられたりしても被害は小さい。
- 前提：tailnet に参加しているのは自分の端末だけ。ほかの人の端末を参加させる場合は、Tailscale の ACL でこの PC へのアクセスを制限するか、認証を入れ直す。
- スマートフォンを紛失した場合は、Tailscale の管理画面からその端末を外す。
- 認証がなくても、CSRF 対策（Rails の標準）とホスト名の制限（`config.hosts`）は有効のまま。
- 最初はパスワード認証（Rails 8 の認証ジェネレーターをもとにした `User` / `Session`）で作ったが、Tailscale 経由でしか使わない運用に決まったため外した（`DropSessionsAndUsers` マイグレーション）。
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
resource  :restart,  only: :create                   # 買い物を終える
resources :purchases, only: :index                   # 履歴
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
- 運用環境は開発環境とは別のフォルダ（`~/Work/shopping-live`、git worktree）に置く。
- 運用 DB は worktree の外（`~/.local/share/shopping/production.sqlite3`）に置き、`DATABASE_PATH` で指定する。worktree を作り直しても残る（coffee-recipes と同じ）。
- 更新、公開、バックアップ、開発環境へのデータのコピーは [genkan](https://github.com/usutani/genkan) で行う（coffee-recipes と同じ）。更新は、DB のバックアップ → master への切り替え → gem・アセット・マイグレーション → サービスの再起動 → `/up` で起動確認。シードは投入しない（品物は普段使いの画面で登録するデータのため）。
- systemd のユーザーサービスとして登録し、`bin/dev -b 127.0.0.1`（`PORT=3101`）で起動する。
- Solid Queue は Puma の中で動かす（`SOLID_QUEUE_IN_PUMA=true`）。
- `tailscale serve` で HTTPS にし、Tailscale につながった端末（PC・スマートフォン）からだけ開けるようにする。インターネットには公開しない。
  - サービスの起動時に `tailscale serve --https=4<PORT>` を設定し、停止時に解除する（genkan がサービスに足した設定による）。URL は `https://<マシン名>.<tailnet>.ts.net:43101/`。
  - Puma は localhost で待ち受ける。
  - Rails は `config.assume_ssl = true` / `config.force_ssl = true` のまま動かす。
  - `config/environments/production.rb` で `*.ts.net` のホスト名を許可する。`".ts.net"` の書き方では1階層のサブドメインしか許可されず、`<PC名>.<tailnet名>.ts.net` が拒否されるため、正規表現 `/(?:[a-z0-9-]+\.)+ts\.net/i` で指定する。
- 死活監視は `/up`。

### 秘密情報
- coffee-recipes と同じく Rails の credentials を使う。
  - 本番モードの `secret_key_base` は `config/credentials.yml.enc` に入れる（Git にコミットする）。
  - 復号の鍵 `config/master.key` は Git に入れない。利用者が自分の PC で `bin/rails credentials:edit` を実行して作り、運用フォルダへ手でコピーする。
  - 鍵をなくした場合は credentials を作り直す。品物のデータは消えない。
- 開発・テストでは master.key は不要。Rails が `tmp/local_secret.txt` を自動生成して使うので、`git clone` して `bin/setup` するだけで動く。

### バックアップ
- 運用環境の SQLite は WAL モードで動くため、動作中に運用 DB（`production.sqlite3`）をそのままコピーしない（直近の変更が抜けたり、壊れたファイルになったりする）。
- バックアップは genkan が作る。アプリには、作る処理を持たない。保存先は DB と同じフォルダの `backups/`（運用環境では `~/.local/share/shopping/backups/`）。
  - 毎日1回、`YYYY-MM-DD.sqlite3` を作り、30日分を残す。
  - 更新の前に `production-YYYYMMDD-HHMMSS.sqlite3` を作り、最新10件を残す。
  - どちらも `VACUUM INTO` で作った完成済みのコピーなので、好きな場所（外付けディスク、別のマシンなど）へそのままコピーしてよい。
- 対象は本体のデータベース（`production.sqlite3`）のみ。cache / queue / cable のデータベースは消えても困らないので対象外。
- 復元：アプリを止め、バックアップファイルを運用 DB（`production.sqlite3`）に上書きコピーし、`-wal` と `-shm` があれば削除して起動する。

## 9. ローカル開発とスマートフォンでの確認

- `bin/dev` で開発サーバーを起動する。既定のポートは 3100（coffee-recipes の 3000 / 3001 と同じ PC で同時に動かせるように）。
- スマートフォンからは `bin/dev --tailscale` で確認する（coffee-recipes の `bin/dev --tailscale` と同じもの）。
  - `tailscale serve --bg --https=4<PORT> localhost:<PORT>` で tailnet 内に HTTPS で公開し、`https://<マシン名>.<tailnet>.ts.net:43100/` を表示する。
  - 自分のホスト名を `RAILS_DEVELOPMENT_HOSTS` に入れて Rails を起動するので、`development.rb` にホストの設定は書かない。
  - サーバーを止めると公開設定を解除する。
- ポートの割り当て：開発 3100 → 43100、運用 3101 → 43101。

## 10. 実装の順番

1. `rails new`（`--skip-docker --skip-kamal --skip-thruster --skip-jbuilder --skip-action-mailer --skip-action-mailbox --skip-action-text --skip-active-storage`）で雛形を作る（credentials は後で利用者が自分の PC で作る）
2. ~~最初の起動時のパスワード設定とログイン、`password:reset` タスク~~（後に外した。5章を参照）
3. 品物の追加・編集・削除（Turbo Frame でその場で編集）
4. 選択と購入済み、準備モード／買い物モード、「買い物を終える」
5. PC での並べ替えとグループ分け（ドラッグ＆ドロップ）
6. 画面の仕上げ（スマートフォンと PC の両対応、ダークモード、PWA）
7. 運用の準備（systemd のユニットファイルの例、バックアップ）

## 11. やらないこと

- オフライン対応（問題が起きたら別途対応する）
- 履歴の編集・削除、集計
- 複数人での利用、マルチテナント
- スマートフォンでの並べ替え
- 多言語対応
- ONCE での運用、Docker でのデプロイ（Dockerfile・Kamal は作らない）
- インターネットへの公開（Tailscale 経由でのみ使う）
- パスワード認証（アクセスの制御は tailnet に任せる）
