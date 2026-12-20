require "test_helper"

class ShoppingsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "show lists only picked items" do
    get shopping_path

    assert_response :success
    assert_select ".item", 2
    assert_select ".item", text: /バナナ/, count: 0
    assert_select ".item--purchased", text: /牛乳/
  end
end
