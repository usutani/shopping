require "test_helper"

class ShoppingsControllerTest < ActionDispatch::IntegrationTest
  test "show lists only picked items" do
    get shopping_path

    assert_response :success
    assert_select ".item", 2
    assert_select ".item", text: /バナナ/, count: 0
    assert_select ".item--purchased", text: /牛乳/
  end

  test "show offers to purchase everything while an item is not purchased" do
    get shopping_path

    assert_select "form[action=?]", shopping_purchase_path
  end

  test "show does not offer to purchase everything when all items are purchased" do
    items(:apple).purchase!

    get shopping_path

    assert_select ".item--purchased", 2
    assert_select "form[action=?]", shopping_purchase_path, count: 0
  end

  test "show does not offer to purchase everything when nothing is picked" do
    Pick.destroy_all

    get shopping_path

    assert_select ".empty-state"
    assert_select "form[action=?]", shopping_purchase_path, count: 0
  end
end
