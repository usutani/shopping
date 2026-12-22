# 「買った」という事実。pick がある間は今回の買い物のチェックを兼ね、外れると履歴だけになる。
class Purchase < ApplicationRecord
  belongs_to :pick, optional: true
end
