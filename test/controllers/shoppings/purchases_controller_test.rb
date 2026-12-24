require "test_helper"

class Shoppings::PurchasesControllerTest < ActionDispatch::IntegrationTest
  test "create purchases every picked item" do
    post shopping_purchase_path

    assert_redirected_to shopping_path
    assert items(:apple).reload.purchased?
    assert items(:milk).reload.purchased?
  end
end
