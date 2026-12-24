class RestartsController < ApplicationController
  def create
    if params[:unconfirmed] && Purchase.where.not(pick_id: nil).exists?
      redirect_to shopping_path, alert: "チェックの付いた品物があります。確認して、もう一度「買い物を終える」を押してください。"
    else
      Pick.restart_all unless params[:unconfirmed]
      redirect_to root_path
    end
  end
end
