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

  def pick!
    pick || create_pick!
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
