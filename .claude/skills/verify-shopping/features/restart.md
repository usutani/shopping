# 新しい買い物を始める

前回の「買った」チェックをすべて外して準備の画面に戻る。どの品物を選んでいたかは引き継ぐ。

## Sub-features

- `restart-cancel` 確認ダイアログでキャンセルすると何も変わらない。
- `restart-accept` OK すると購入済みがすべて「選択」に戻り、準備の画面に移る。

## How to get to it (user POV)

- 買い物の画面の一番下にある「新しい買い物を始める」を押す。

## Driving it with verify

Preconditions:

- `$V up` した直後。「牛乳」だけが選択済み。

- **購入済みを作る。** `$V click button 玉ねぎ`、`$V expect button 玉ねぎ --pressed true`、`$V click link 買い物`、`$V click button 牛乳`、`$V expect button 牛乳 --pressed true`。`$V db restart-before` で「牛乳」が `purchased`、「玉ねぎ」が `picked`。
- **キャンセル。** `$V click button 新しい買い物を始める --dismiss`、`$V expect-url /shopping`、`$V expect button 牛乳 --pressed true`。`$V db restart-cancel` は `restart-before` と同じ。
- **始める。** `$V click button 新しい買い物を始める --accept`、`$V expect-url /`、`$V expect button 牛乳 --pressed true`、`$V expect button 玉ねぎ --pressed true`。
- **保存の確認。** `$V db restart-after`。「牛乳」と「玉ねぎ」が `picked`、`purchased` は 1 つもない。
- **証拠。** `$V click link 買い物`、`$V expect button 牛乳 --pressed false`、`$V screenshot restart`。

## Gotchas

- 始めたあとの準備の画面では「牛乳」が `pressed=true` になる。選択が引き継がれた正しい状態で、チェックの外し漏れではない。
- 元に戻す操作はない。やり直すには `down` して `up` する。
