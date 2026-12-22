# 検証用の DB に入れる初期データ（scripts/verify up から bin/rails runner で実行する）。
abort "Refusing to seed: not a verify-shopping database" unless ENV["DATABASE_URL"].to_s.include?("/tmp/verify-shopping/")

[ %w[ 牛乳 卵 ], %w[ 玉ねぎ にんじん ] ].each.with_index do |names, position|
  group = Group.create!(position: position)
  names.each { |name| group.items.create!(name: name) }
end
Item.find_by!(name: "牛乳").pick!
