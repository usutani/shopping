require "test_helper"

class PickTest < ActiveSupport::TestCase
  test "restart clears purchases but keeps picks" do
    assert_no_difference -> { Pick.count } do
      Pick.restart_all
    end

    assert_not items(:milk).reload.purchased?
    assert items(:milk).picked?
  end

  test "restart keeps the history" do
    Pick.restart_all

    assert_equal [ "牛乳" ], Purchase.pluck(:item_name)
  end

  test "purchasing the same item after restart adds another entry" do
    Pick.restart_all
    items(:milk).purchase!

    assert_equal [ "牛乳", "牛乳" ], Purchase.pluck(:item_name)
    assert items(:milk).reload.purchased?
  end

  test "purchase all purchases picked items only" do
    Pick.purchase_all

    assert items(:apple).reload.purchased?
    assert items(:milk).reload.purchased?
    assert_not items(:banana).reload.picked?
  end

  test "purchase all keeps existing purchases" do
    purchases(:milk).update!(created_at: 1.hour.ago)

    assert_no_changes -> { purchases(:milk).reload.attributes } do
      Pick.purchase_all
    end
    assert_equal [ "りんご", "牛乳" ], Purchase.pluck(:item_name).sort
  end

  test "purchase all twice records each item once" do
    Pick.purchase_all

    assert_no_difference -> { Purchase.count } do
      Pick.purchase_all
    end
  end

  test "purchase all records items in the order on the screen" do
    items(:banana).pick!
    items(:banana).move_to groups(:fruits), 0
    Purchase.delete_all

    Pick.purchase_all

    assert_equal [ "バナナ", "りんご", "牛乳" ], Purchase.order(:created_at, :id).pluck(:item_name)
  end
end
