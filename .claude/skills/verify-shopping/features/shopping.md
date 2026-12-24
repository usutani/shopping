# 買い物モードでチェックする

お店で使う画面。選んだ品物だけが並び、押すと「買った」のチェックが付く／外れる。

## Sub-features

- `shopping-list` 選んだ品物だけが、グループの区切りを保って並ぶ。
- `shopping-buy` 押すと購入済みになり、チェック印と取り消し線が付く。
- `shopping-undo` もう一度押すと取り消せる。
- `shopping-phone` スマートフォンの画面でもタップでチェックできる。
- `shopping-all` 「すべてチェックする」で、残りの品物がまとめて購入済みになる。残りがなければボタンは出ない。
- `shopping-empty` 1 つも選んでいないと案内が出る。

## How to get to it (user POV)

- 上の「買い物」を押す。
- `/shopping` を直接開く。

## Driving it with verify

Preconditions:

- `$V up` した直後。「牛乳」だけが選択済み。

- **2 つ目のグループからも選ぶ。** `$V click button 玉ねぎ`、`$V expect button 玉ねぎ --pressed true`。
- **画面を開く。** `$V click link 買い物`、`$V expect-url /shopping`、`$V expect button 卵 --absent`。`$V snapshot shopping-list` で「牛乳」と「玉ねぎ」が別々の list に入っている。
- **買った。** `$V click button 牛乳`、`$V expect button 牛乳 --pressed true`。`$V db shopping-buy` で「牛乳」が `purchased`、「玉ねぎ」が `picked`。
- **見た目。** `$V screenshot shopping-buy` を撮って開く。「牛乳」にチェック印と取り消し線がある。
- **取り消す。** `$V click button 牛乳`、`$V expect button 牛乳 --pressed false`。`$V db shopping-undo` で「牛乳」が `picked`。
- **スマートフォンで直接開く。** `$V viewport phone`、`$V goto /shopping`、`$V click button 玉ねぎ`、`$V expect button 玉ねぎ --pressed true`。
- **すべてチェックするのをキャンセル。** `$V db shopping-all-before` で「牛乳」が `picked`、「玉ねぎ」が `purchased`。`$V click button すべてチェックする --dismiss`、`$V expect-url /shopping`、`$V expect button 牛乳 --pressed false`。`$V db shopping-all-cancel` は `shopping-all-before` と同じ。
- **すべてチェックする。** `$V click button すべてチェックする --accept`、`$V expect-url /shopping`、`$V expect button 牛乳 --pressed true`、`$V expect button 玉ねぎ --pressed true`、`$V expect button すべてチェックする --absent`。`$V screenshot shopping-all` を撮って開く。`$V db shopping-all-after` で「牛乳」と「玉ねぎ」が `purchased`、「卵」と「にんじん」が `unpicked`、最後の 2 行が `牛乳 | attached`、`玉ねぎ | attached`。
- **空の画面。** `$V goto /`、`$V click button 牛乳`、`$V expect button 牛乳 --pressed false`、`$V click button 玉ねぎ`、`$V expect button 玉ねぎ --pressed false`、`$V click link 買い物`。`$V snapshot shopping-empty` に「「準備」で今回買う品物を選んでください。」が出て、「すべてチェックする」がない。

## Gotchas

- 取り消し線は `snapshot` に出ない。スクリーンショットで見る。
- 購入済みの品物も一覧から消えない。
