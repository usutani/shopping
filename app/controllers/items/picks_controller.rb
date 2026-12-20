class Items::PicksController < ApplicationController
  include ItemScoped

  def create
    @item.pick!
    redirect_to root_path
  end

  def destroy
    @item.unpick!
    redirect_to root_path, status: :see_other
  end
end
