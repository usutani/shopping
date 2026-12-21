class Group < ApplicationRecord
  has_many :items, -> { order(:position, :id) }, dependent: :destroy

  scope :ordered, -> { order(:position, :id) }

  class << self
    def insert_at(index)
      transaction do
        group = new
        groups = ordered.to_a
        groups.insert(index.to_i.clamp(0, groups.size), group).each.with_index do |g, position|
          g.position = position
          g.save!
        end
        group
      end
    end

    def last_or_create
      ordered.last || create!
    end
  end

  def remove_if_empty
    destroy if items.reload.none?
  end
end
