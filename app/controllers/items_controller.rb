class ItemsController < ApplicationController
  before_action :set_item, only: %i[ edit update destroy ]

  def index
    @groups = Group.ordered.includes(items: :pick)
    @item = Item.new
  end

  def create
    item = Item.new(item_params)

    if item.save
      redirect_to root_path
    else
      redirect_to root_path, alert: "品物の名前を入力してください。"
    end
  end

  def edit
  end

  def update
    if @item.update(item_params)
      redirect_to root_path
    else
      redirect_to root_path, alert: "品物の名前を入力してください。"
    end
  end

  def destroy
    @item.destroy!
    redirect_to root_path, status: :see_other
  end

  private
    def set_item
      @item = Item.find(params[:id])
    end

    def item_params
      params.expect(item: [ :name ])
    end
end
