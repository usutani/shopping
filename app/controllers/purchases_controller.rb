class PurchasesController < ApplicationController
  def index
    @purchases_by_date = Purchase.order(created_at: :desc, id: :desc).group_by { |purchase| purchase.created_at.to_date }
  end
end
