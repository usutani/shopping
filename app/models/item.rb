class Item < ApplicationRecord
  include Pickable, Positioned

  belongs_to :group

  normalizes :name, with: ->(name) { name.strip }
  validates :name, presence: true
end
