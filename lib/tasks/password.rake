namespace :password do
  desc "パスワードを初期化する（次のアクセスで初回設定画面に戻る。品物などのデータは残る）"
  task reset: :environment do
    User.destroy_all
    puts "パスワードを初期化しました。次にアクセスしたときに、新しいパスワードを設定してください。"
  end
end
