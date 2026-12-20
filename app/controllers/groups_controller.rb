class GroupsController < ApplicationController
  def create
    item = Item.find(params[:item_id])

    Group.transaction do
      item.move_to Group.insert_at(params[:position]), 0
    end

    head :no_content
  end
end
