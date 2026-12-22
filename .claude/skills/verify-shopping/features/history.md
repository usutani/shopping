# 買い物の履歴を見る

買った品物が、日ごとに新しい順で時刻付きで並ぶ。新しい買い物を始めても、品物を変えても残る。見るだけの画面。

## Sub-features

- `history-empty` まだ何も買っていないと案内が出る。
- `history-buy` 買った品物が、今日の日付の下に時刻付きで出る。
- `history-undo` 「買った」を取り消すと履歴からも消える。
- `history-restart` 新しい買い物を始めても残り、同じ品物をまた買うと 2 件になる。
- `history-keep` 品物の名前を変えても、選択を外しても、削除しても、買ったときの名前で残る。
- `history-phone` スマートフォンの画面でも崩れない。

## How to get to it (user POV)

- 上の「履歴」を押す。
- `/purchases` を直接開く。

## Driving it with verify

Preconditions:

- `$V up` した直後。「牛乳」だけが選択済みで、履歴はない。

- **空の画面。** `$V click link 履歴`、`$V expect-url /purchases`。`$V snapshot history-empty` に「買った品物がここに残ります。」が出る。`$V db history-before` の `history | pick` の表に行がない。
- **買った。** `$V click link 買い物`、`$V click button 牛乳`、`$V expect button 牛乳 --pressed true`、`$V click link 履歴`。`$V snapshot history-buy` に今日の日付の heading と「牛乳」、時刻が出る。`$V db history-buy` の最後の行が `牛乳 | attached`。
- **取り消す。** `$V click link 買い物`、`$V click button 牛乳`、`$V expect button 牛乳 --pressed false`、`$V click link 履歴`。`$V snapshot history-undo` に「買った品物がここに残ります。」が出る。`$V db history-undo` の `history | pick` の表に行がない。
- **始め直しても残る。** `$V click link 買い物`、`$V click button 牛乳`、`$V expect button 牛乳 --pressed true`、`$V click button 新しい買い物を始める --accept`、`$V expect-url /`。`$V db history-restart` で「牛乳」が `picked`、最後の行が `牛乳 | detached`。
- **また買う。** `$V click link 買い物`、`$V expect button 牛乳 --pressed false`、`$V click button 牛乳`、`$V expect button 牛乳 --pressed true`、`$V click link 履歴`。`$V snapshot history-again` に「牛乳」が 2 件。`$V db history-again` の最後の 2 行が `牛乳 | attached`、`牛乳 | detached`。
- **名前を変える。** `$V click link 準備`、`$V click link 牛乳を編集`、`$V fill 品物の名前 低脂肪牛乳 --within .item-editor`、`$V click button 保存`、`$V expect button 低脂肪牛乳 --pressed true`。
- **選択を外す。** `$V click button 低脂肪牛乳`、`$V expect button 低脂肪牛乳 --pressed false`。`$V db history-unpick` で「低脂肪牛乳」が `unpicked`、最後の 2 行がどちらも `牛乳 | detached`。
- **購入済みのまま削除する。** `$V click button 卵`、`$V expect button 卵 --pressed true`、`$V click link 買い物`、`$V click button 卵`、`$V expect button 卵 --pressed true`、`$V click link 準備`、`$V click link 卵を編集`、`$V click button 削除 --accept`、`$V expect button 卵 --absent`。`$V db history-keep` の最後の 3 行が `卵 | detached`、`牛乳 | detached`、`牛乳 | detached`。
- **スマートフォンで直接開く。** `$V viewport phone`、`$V goto /purchases`。`$V snapshot history-phone` に「卵」「牛乳」「牛乳」の順で出る。
- **証拠。** `$V screenshot history-phone` を撮って開く。品物の名前が左、時刻が右に並ぶ。

## Gotchas

- `attached` は今回の買い物のチェックを兼ねている記録、`detached` は履歴だけになった記録。
- 日付をまたぐ表示は画面の操作だけでは作れない。このスキルでは確かめられない。
