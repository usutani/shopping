class Pick < ApplicationRecord
  belongs_to :item
  has_one :purchase, dependent: :nullify

  def self.restart_all
    Purchase.where.not(pick_id: nil).update_all(pick_id: nil)
  end

  def self.purchase_all
    transaction do
      where.missing(:purchase).joins(item: :group).preload(:item)
        .order("groups.position", "groups.id", "items.position", "items.id")
        .each { |pick| pick.item.purchase! }
    end
  end

  def purchased?
    purchase.present?
  end
end
