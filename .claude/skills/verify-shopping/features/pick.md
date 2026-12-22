# 今回買う品物を選ぶ

準備の画面で品物を押すと、今回買う分として選ぶ／外すが切り替わる。選んだ品物だけが買い物の画面に出る。

## Sub-features

- `pick-on` 未選択の品物を選ぶ。
- `pick-off` 選んだ品物を外す。
- `pick-shopping` 選んだ品物だけが買い物の画面に出る。
- `pick-phone` スマートフォンの画面でもタップで選べる。

## How to get to it (user POV)

- 上の「準備」を押す（最初に開く画面）。
- 品物の名前の行を押す。

## Driving it with verify

Preconditions:

- `$V up` した直後。「牛乳」だけが選択済み。

- **操作前。** `$V db pick-before`。「牛乳」が `picked`、「卵」が `unpicked`。
- **選ぶ。** `$V click button 卵`、`$V expect button 卵 --pressed true`。
- **外す。** `$V click button 牛乳`、`$V expect button 牛乳 --pressed false`。
- **保存の確認。** `$V db pick-after`。「卵」が `picked`、「牛乳」が `unpicked`。
- **買い物の画面。** `$V click link 買い物`、`$V expect-url /shopping`、`$V expect button 卵 --pressed false`、`$V expect button 牛乳 --absent`、`$V expect button 玉ねぎ --absent`。
- **スマートフォン。** `$V viewport phone`、`$V click button にんじん`、`$V expect button にんじん --pressed true`。
- **証拠。** `$V screenshot pick-phone` を撮って開く。選んだ品物に背景色とチェック印が付いている。

## Gotchas

- `pressed` の意味は画面で違う。準備の画面では「選んだ」、買い物の画面では「買った」。
- `viewport` を切り替えると準備の画面を開き直す。
- 購入済みの品物の選択を外すと「買った」のチェックは消えるが、履歴には残る。
