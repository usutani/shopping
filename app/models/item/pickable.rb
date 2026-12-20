module Item::Pickable
  extend ActiveSupport::Concern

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
  def pick!
    pick || create_pick!
  rescue ActiveRecord::RecordNotUnique
    association(:pick).reset
    pick
  end

  def unpick!
    pick&.destroy!
    association(:pick).reset
  end

  def purchase!
    pick!.update!(purchased_at: Time.current) unless purchased?
  end

  def unpurchase!
    pick&.update!(purchased_at: nil)
  end
end
