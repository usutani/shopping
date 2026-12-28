class GroupsController < ApplicationController
  def create
    item = Item.find(params[:item_id])

    group = Group.transaction do
      Group.insert_at(params[:position]).tap { |new_group| item.move_to new_group, 0 }
    end

    render json: { id: group.id }, status: :created
  end
end
