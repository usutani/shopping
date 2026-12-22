module Item::Pickable
  extend ActiveSupport::Concern

  PICK_ATTEMPTS = 3

  included do
    has_one :pick, dependent: :destroy

    scope :picked, -> { joins(:pick) }
  end

  def picked?
    pick.present?
  end

  def purchased?
    picked? && pick.purchased?
  end

  # 素早い2回のタップなどで同時に作られたときは、先にできた Pick を使う。
  # 読み直すまでの間にその Pick が消されていたら、もう一度作る。
  def pick!
    attempts ||= 1
    pick || create_pick!
  rescue ActiveRecord::RecordNotUnique
    association(:pick).reset
    raise if attempts >= PICK_ATTEMPTS

    attempts += 1
    retry
  end

  def unpick!
    pick&.destroy!
    association(:pick).reset
  end

  def purchase!
    Purchase.create_or_find_by!(pick: pick!) { |purchase| purchase.item_name = name } unless purchased?
  end

  def unpurchase!
    pick&.purchase&.destroy!
    association(:pick).reset
  end
end
