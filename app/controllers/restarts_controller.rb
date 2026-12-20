class RestartsController < ApplicationController
  def create
    Pick.restart_all
    redirect_to root_path
  end
end
