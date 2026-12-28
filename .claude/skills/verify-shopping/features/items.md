# 品物の追加・編集・削除

準備の画面で品物（買い物の候補）を追加し、その場で名前を直し、確認のうえで削除できる。

## Sub-features

- `items-add` 追加した品物が、最後のグループの末尾に未選択で入る。
- `items-add-keep` 追加欄に入力している途中で品物を選んでも、入力した文字が残る。
- `items-add-blank` 空白だけの名前は追加されず、メッセージが出る。
- `items-edit` その場で名前を変えて保存できる。
- `items-edit-cancel` キャンセルすると元の名前のまま。追加欄や他の編集欄に入力中の文字は残る。
- `items-edit-keep` 編集中に別の品物を選んでも、編集欄が閉じない。
- `items-delete` 確認ダイアログで OK すると消え、キャンセルすると残る。
- `items-empty` 品物が 1 つもないと案内が出る。

## How to get to it (user POV)

- 追加：準備の画面の下にある欄に入力し、「追加」を押すか Enter を押す。
- 編集・削除：品物の右の鉛筆（PC ではマウスを載せると見える）を押す。

## Driving it with verify

Preconditions:

- `$V up` した直後。`items-empty` だけは `$V up --empty` した環境を使う。

- **ボタンで追加。** `$V fill 品物の名前 "  豆腐  " --within .new-item`、`$V click button 追加`、`$V expect button 豆腐 --pressed false`。`$V db items-add` で品物の最後の行が `1 | 2 | 豆腐 | unpicked`。
- **Enter で追加。** `$V fill 品物の名前 パン --within .new-item`、`$V press Enter`、`$V expect button パン`。
- **入力中に品物を選ぶ。** `$V fill 品物の名前 "　納豆　" --within .new-item`、`$V click button 卵`、`$V expect button 卵 --pressed true`。`$V snapshot items-add-keep` で追加欄の値が「　納豆　」のまま。`$V click button 追加`、`$V expect button 納豆`（全角スペースなし）。`$V snapshot items-add-kept` で追加欄が空。
- **空白だけ。** `$V fill 品物の名前 "   " --within .new-item`、`$V click button 追加`。`$V snapshot items-add-blank` に alert と「品物の名前を入力してください。」が出る。`$V db` の行は増えない。
- **編集中に別の品物を選ぶ。** `$V click link 豆腐を編集`、`$V click button 玉ねぎ`、`$V expect button 玉ねぎ --pressed true`、`$V expect button 保存 --within .item-editor`。編集欄が開いたまま。
- **保存。** `$V fill 品物の名前 木綿豆腐 --within .item-editor`、`$V click button 保存`、`$V expect button 木綿豆腐`、`$V expect button 豆腐 --absent`。
- **キャンセル。** `$V click link パンを編集`、`$V fill 品物の名前 食パン --within .item-editor`、`$V click link キャンセル`、`$V expect button パン`、`$V expect button 食パン --absent`。
- **入力中にキャンセル。** `$V fill 品物の名前 納豆 --within .new-item`、`$V click link パンを編集`、`$V click link キャンセル`、`$V expect button パン`。`$V snapshot items-edit-cancel-keep` で追加欄の値が「納豆」のまま。`$V fill 品物の名前 "" --within .new-item` で空に戻す。
- **削除をやめる。** `$V click link パンを編集`、`$V click button 削除 --dismiss`。「「パン」を削除しますか？」と表示され、`$V db` に「パン」が残る。
- **削除する。** `$V click button 削除 --accept`、`$V expect button パン --absent`。`$V db items-delete` に「パン」がない。
- **空の画面。** `--empty` の環境で `$V snapshot items-empty`。「品物を追加してください。」が出る。`$V fill 品物の名前 牛乳 --within .new-item`、`$V click button 追加`、`$V expect button 牛乳` で最初の品物を追加できる。
- **証拠。** `$V screenshot items` を撮って開く。

## Gotchas

- 名前の前後の空白（全角スペースも）は保存時に取り除かれる。`expect` には空白なしの名前を渡す。
- 完全に空の欄は、ブラウザーの必須チェックで止まり送信されない。メッセージを確かめるには空白だけを入れる。
- 編集欄を開いている間、その品物のボタンと鉛筆は画面にない。
- グループの最後の 1 つを削除すると、グループも消える。
