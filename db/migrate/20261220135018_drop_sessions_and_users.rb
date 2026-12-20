# パスワード認証をやめたため、ログイン用のテーブルを削除する（アクセスの制御は tailnet に任せる）
class DropSessionsAndUsers < ActiveRecord::Migration[8.1]
  def change
    drop_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :ip_address
      t.string :user_agent

      t.timestamps
    end

    drop_table :users do |t|
      t.string :password_digest, null: false

      t.timestamps
    end
  end
end
