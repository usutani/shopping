module Item::Positioned
  extend ActiveSupport::Concern

  included do
    before_validation :append_to_last_group, on: :create
    after_destroy :remove_empty_group, unless: :destroyed_by_association
  end

  def move_to(new_group, index)
    transaction do
      old_group = group

      siblings = new_group.items.where.not(id: id).to_a
      siblings.insert(index.to_i.clamp(0, siblings.size), self)

      siblings.each.with_index do |item, position|
        if item == self
          update!(group: new_group, position: position)
        else
          item.update_column(:position, position)
        end
      end

      old_group.remove_if_empty unless old_group == new_group
    end
  end

  private
    def append_to_last_group
      self.group ||= Group.last_or_create
      self.position = (group.items.maximum(:position) || -1) + 1
    end

    def remove_empty_group
      group.remove_if_empty
    end
end
