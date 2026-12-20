require "test_helper"

class RestartsControllerTest < ActionDispatch::IntegrationTest
  test "create clears purchases and keeps picks" do
    post restart_path

    assert_redirected_to root_path
    assert_not items(:milk).reload.purchased?
    assert items(:milk).picked?
  end
end
