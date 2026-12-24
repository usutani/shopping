require "test_helper"

class RestartsControllerTest < ActionDispatch::IntegrationTest
  test "create clears purchases and keeps picks" do
    post restart_path

    assert_redirected_to root_path
    assert_not items(:milk).reload.purchased?
    assert items(:milk).picked?
  end

  test "unconfirmed create keeps purchases checked since the page was shown" do
    post restart_path, params: { unconfirmed: true }

    assert_redirected_to shopping_path
    assert items(:milk).reload.purchased?

    follow_redirect!
    assert_select ".flash--alert"
    assert_select ".restart button[data-turbo-confirm]"
    assert_select ".restart input[name=unconfirmed]", count: 0
  end

  test "unconfirmed create finishes when nothing is checked" do
    delete item_purchase_path(items(:milk))
    get shopping_path
    assert_select ".restart input[name=unconfirmed]"

    post restart_path, params: { unconfirmed: true }

    assert_redirected_to root_path
  end
end
