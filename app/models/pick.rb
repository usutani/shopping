class Pick < ApplicationRecord
  belongs_to :item
  has_one :purchase, dependent: :nullify

  def self.restart_all
    Purchase.where.not(pick_id: nil).update_all(pick_id: nil)
  end

  def purchased?
    purchase.present?
  end
end
