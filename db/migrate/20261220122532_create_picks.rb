class CreatePicks < ActiveRecord::Migration[8.1]
  def change
    create_table :picks do |t|
      t.references :item, null: false, foreign_key: true, index: { unique: true }
      t.datetime :purchased_at

      t.timestamps
    end
  end
end
