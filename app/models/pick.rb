class Pick < ApplicationRecord
  belongs_to :item

  def self.restart_all
    update_all(purchased_at: nil, updated_at: Time.current)
  end

  def purchased?
    purchased_at.present?
  end
end
