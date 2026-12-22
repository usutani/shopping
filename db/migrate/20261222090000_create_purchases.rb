# 「買った」を picks の列ではなく Purchase の行で表し、買い物を始め直しても履歴が残るようにする
class CreatePurchases < ActiveRecord::Migration[8.1]
  def up
    create_table :purchases do |t|
      t.references :pick, index: { unique: true }
      t.string :item_name, null: false

      t.timestamps
    end

    execute <<~SQL
      INSERT INTO purchases (pick_id, item_name, created_at, updated_at)
      SELECT picks.id, items.name, picks.purchased_at, picks.purchased_at
      FROM picks JOIN items ON items.id = picks.item_id
      WHERE picks.purchased_at IS NOT NULL
      ORDER BY picks.purchased_at, picks.id
    SQL

    # SQLite の列の削除は picks を作り直す。参照されていない状態で行うため、外部キーは最後に付ける
    remove_column :picks, :purchased_at
    add_foreign_key :purchases, :picks
  end

  def down
    add_column :picks, :purchased_at, :datetime

    execute <<~SQL
      UPDATE picks
      SET purchased_at = (SELECT created_at FROM purchases WHERE purchases.pick_id = picks.id)
    SQL

    drop_table :purchases
  end
end
