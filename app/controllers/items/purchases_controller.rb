class Items::PurchasesController < ApplicationController
  include ItemScoped

  def create
    @item.purchase!
    redirect_to shopping_path
  end

  def destroy
    @item.unpurchase!
    redirect_to shopping_path, status: :see_other
  end
end
