---
name: verify-shopping
description: 買い物メモ（この Rails アプリの Web 画面）を隔離した環境で起動し、本物の Chromium でユーザーと同じように操作して、変更が動くことを証拠付きで確かめる。画面・Turbo / Stimulus・ドラッグ＆ドロップ・品物の状態に関わる変更をしたとき、バグを画面で再現したいとき、「動作確認して」「スクリーンショットを撮って」と言われたときに使う。
---

# 買い物メモの動作検証

`bin/rails test` はブラウザーを動かさないので、Turbo の部分更新、確認ダイアログ、ドラッグ＆ドロップ、スマートフォン表示はこのスキルで確かめる。

操作はすべて `scripts/verify` で行う。以下、リポジトリのルートで次を実行した前提で書く。

```bash
V=.claude/skills/verify-shopping/scripts/verify
$V help
```

必要なもの：`bundle check` が通ること、Node 22 以上、Chromium（別の場所なら `CHROMIUM=<パス>`）、`sqlite3`、Linux（`/proc` と `ss` を使う）。gem や npm パッケージの追加は要らない。

**触ってはいけないもの：** 3101 は利用者が毎日使っている本番、3100 は利用者の開発サーバー。どちらも操作しない。`storage/development.sqlite3` と `~/.local/share/shopping/` も使わない。`scripts/verify` は専用の DB とポートしか使わないので、必ずこれを通す。

## Launch

```bash
$V up           # 初期データあり
$V up --empty   # 品物なし（空の画面を確かめるとき）
```

空の DB の作成、マイグレーション、初期データの投入、`bin/dev` の起動（3110〜3199 の空きポート）、ブラウザーの起動、`doctor` までを行う。約 3 秒。`doctor` の `ok` が並び、`evidence:` の行が出て終了コード 0 なら操作できる。途中で失敗したら、起動した分は自動で片付く。

初期データ（`scripts/seed.rb`）：グループ 1 が「牛乳」（選択済み）と「卵」、グループ 2 が「玉ねぎ」と「にんじん」。

コードの変更は development モードの再読み込みで反映される。`config/`、`Gemfile`、マイグレーションを変えたときは `down` してから `up` し直す。

環境は何組でも並べて動かせる。独立した確認は、環境を分けて同時に流すと速い。複数あるときは `up` が表示する `run:` の値で選ぶ。

```bash
VERIFY_RUN=20261222090058-42304 $V snapshot
```

## Doctor

```bash
$V doctor
```

読み取りだけの確認。サーバーのプロセス、ポートの持ち主、隔離した DB を使っていること、画面の表示、ブラウザー、起動時と同じコミットかを見る。様子がおかしいときは最初に実行する。`FAIL` が出たら、その環境は操作せず `down` して `up` し直す。

## Drive

何を確かめるかは [features/README.md](features/README.md) から該当する機能を選び、その手順に従う。

```bash
$V click button 卵
$V expect button 卵 --pressed true
$V fill 品物の名前 豆腐 --within .new-item
$V click button 追加
$V drag 牛乳 --after 玉ねぎ
$V click link パンを編集
$V click button 削除 --accept
$V viewport phone
```

- 要素はロールと名前（完全一致）で指す。名前が分からなければ `$V snapshot` で調べる。
- 「品物の名前」の欄は、追加欄（`.new-item`）と編集欄（`.item-editor`）の 2 つある。`--within` で絞る。
- 同じ名前が 2 つ以上あるとエラーになる。
- `click` などは通信が落ち着くまで待つ。結果は `sleep` ではなく `expect` で待つ。
- 確認ダイアログの文言は表示される。`--accept` か `--dismiss` のない操作でダイアログが出ると失敗する。
- コマンドの実行中に HTTP 4xx / 5xx や JavaScript の例外が起きると、そのコマンドは失敗する。
- 失敗は `FAIL:` と終了コード 1。

## Evidence

証拠は `tmp/verify-shopping/<run>/evidence/`（Git の対象外）に残る。

| 取り方 | ファイル |
|---|---|
| `$V snapshot LABEL` | `LABEL.aria.txt`（URL、画面、ボタンの状態） |
| `$V screenshot LABEL` | `LABEL.png` |
| `$V db LABEL` | `LABEL.db.txt`（グループ、並び順、状態、買った記録） |
| 自動 | `commands.log`（操作と結果）、`server.log`（リクエスト） |

証明の基準：

- ユーザーと同じ経路で操作する。`curl` での POST、`rails runner`、JavaScript の直接実行で状態を作って「動いた」としない。
- 操作の前と後の両方を残す。最後の画面だけでは証明にならない。
- 画面と DB の両方を確かめる。`db` は読み取り専用。
- スクリーンショットは撮るだけでなく、開いて見る。取り消し線や余白は `snapshot` には出ない。
- 確かめられなかったことは、実行したコマンドと理由を添えて報告する。

`tailscale serve` 経由の表示、本番モード、実機のスマートフォン、`BackupJob` は、このスキルでは確かめられない。

## Cleanup

```bash
$V down
```

`up` が記録した pid のサーバーとブラウザーだけを止め、DB とブラウザーのプロファイルを消す。証拠は残る。失敗したときも必ず実行する。`pkill ruby` や `pkill chromium` は、本番と利用者のブラウザーを巻き込むので使わない。

`log/development.log` には検証のリクエストも書き込まれる（通常の開発サーバーと共用）。

## Helpers

- `scripts/verify`：上のすべてのコマンド。
- `scripts/seed.rb`：初期データ。`up` が呼ぶので直接は実行しない。
