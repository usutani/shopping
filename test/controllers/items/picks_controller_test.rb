require "test_helper"

class Items::PicksControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "create" do
    post item_pick_path(items(:banana))

    assert_redirected_to root_path
    assert items(:banana).reload.picked?
  end

  test "destroy" do
    delete item_pick_path(items(:apple))

    assert_redirected_to root_path
    assert_not items(:apple).reload.picked?
  end
end
