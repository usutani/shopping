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
end
