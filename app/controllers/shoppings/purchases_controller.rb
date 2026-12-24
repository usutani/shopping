class Shoppings::PurchasesController < ApplicationController
  def create
    Pick.purchase_all
    redirect_to shopping_path
  end
end
