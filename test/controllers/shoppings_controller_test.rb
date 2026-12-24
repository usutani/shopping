require "test_helper"

class ShoppingsControllerTest < ActionDispatch::IntegrationTest
  test "show lists only picked items" do
    get shopping_path

    assert_response :success
    assert_select ".item", 2
    assert_select ".item", text: /バナナ/, count: 0
    assert_select ".item--purchased", text: /牛乳/
  end

  test "finishing asks for confirmation only while something is checked" do
    get shopping_path
    assert_select ".restart button[data-turbo-confirm]", text: "買い物を終える"

    delete item_purchase_path(items(:milk))
    follow_redirect!
    assert_select ".restart button", text: "買い物を終える"
    assert_select ".restart button[data-turbo-confirm]", count: 0

    post item_purchase_path(items(:milk))
    follow_redirect!
    assert_select ".restart button[data-turbo-confirm]", text: "買い物を終える"
  end
end
