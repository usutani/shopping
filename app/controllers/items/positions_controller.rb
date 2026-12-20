class Items::PositionsController < ApplicationController
  include ItemScoped

  def update
    @item.move_to Group.find(params[:group_id]), params[:position]
    head :no_content
  end
end
