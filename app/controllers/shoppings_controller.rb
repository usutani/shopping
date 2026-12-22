class ShoppingsController < ApplicationController
  def show
    @groups = Group.ordered.includes(items: { pick: :purchase })
  end
end
