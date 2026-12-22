# 並べ替えとグループ分け

PC では、品物の左の取っ手をドラッグして並び順を変え、別のグループへ移し、グループの間に落として新しいグループを作れる。スマートフォンではできない。

## Sub-features

- `reorder-within` 同じグループの中で並べ替える。
- `reorder-move` 別のグループへ移す。
- `reorder-new-group` グループの間に落とすと、新しいグループができる。
- `reorder-empty-group` 品物がなくなったグループは消える。
- `reorder-phone` スマートフォンでは取っ手が出ない。

## How to get to it (user POV)

- PC の準備の画面で、品物の左の「⋮⋮」をつかんで動かす。

## Driving it with verify

Preconditions:

- `$V up` した直後。画面は `desktop`。

- **グループ内。** `$V db reorder-before`、`$V drag にんじん --before 玉ねぎ`。`$V db reorder-within` でグループ 1 が「にんじん」「玉ねぎ」の順。
- **別のグループへ。** `$V drag 牛乳 --after 玉ねぎ`。`$V db reorder-move` でグループ 1 が「にんじん」「玉ねぎ」「牛乳」、グループ 0 は「卵」だけ。「牛乳」は `picked` のまま。
- **新しいグループ。** `$V drag 玉ねぎ --gap 2`。`$V db reorder-new-group` で「玉ねぎ」だけのグループが最後にできる。`--gap` は 0 が先頭、グループの数が末尾。
- **グループが消える。** `$V drag 卵 --after 牛乳`。`$V db reorder-empty-group` で「卵」が「牛乳」の後ろに入り、グループは 2 つになる。
- **開き直しても同じ。** `$V goto /`、`$V snapshot reorder-reload`。1 つ目の list が「にんじん」「牛乳」「卵」、2 つ目が「玉ねぎ」。
- **見た目。** `$V screenshot reorder` を撮って開く。グループの間に余白がある。
- **スマートフォン。** `$V viewport phone`、`$V drag 卵 --before 牛乳`。`FAIL: ... not visible` と終了コード 1 になるのが正しい。`$V screenshot reorder-phone` に「⋮⋮」がない。

## Gotchas

- `db` の `group` と `position` は並び順を決める数で、連番とは限らない（品物やグループが抜けた後は飛ぶ）。数ではなく順番を比べる。
- `position` が抜けていても不具合ではない。
- 取っ手は読み上げの対象外なので `snapshot` に出ない。
- 保存に失敗すると「並べ替えを保存できませんでした。」のダイアログが出て、コマンドも失敗する。
