require "test_helper"

class PickTest < ActiveSupport::TestCase
  test "restart clears purchases but keeps picks" do
    assert_no_difference -> { Pick.count } do
      Pick.restart_all
    end

    assert_not items(:milk).reload.purchased?
    assert items(:milk).picked?
  end
end
