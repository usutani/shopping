require "test_helper"

class Items::PurchasesControllerTest < ActionDispatch::IntegrationTest
  test "create" do
    post item_purchase_path(items(:apple))

    assert_redirected_to shopping_path
    assert items(:apple).reload.purchased?
  end

  test "destroy" do
    delete item_purchase_path(items(:milk))

    assert_redirected_to shopping_path
    assert_not items(:milk).reload.purchased?
  end
end
