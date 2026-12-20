require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "requires sign in" do
    get root_path
    assert_redirected_to new_session_path
  end

  test "new" do
    get new_session_path
    assert_response :success
  end

  test "create with the right password" do
    post session_path, params: { password: "password" }

    assert_redirected_to root_url
    assert cookies[:session_id].present?
  end

  test "create with a wrong password" do
    post session_path, params: { password: "wrong" }

    assert_redirected_to new_session_path
    assert_nil cookies[:session_id]
  end

  test "destroy" do
    sign_in_as users(:one)

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:session_id]
  end
end
