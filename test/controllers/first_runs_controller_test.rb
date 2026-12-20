require "test_helper"

class FirstRunsControllerTest < ActionDispatch::IntegrationTest
  setup { User.destroy_all }

  test "redirects to first run when there is no user" do
    get root_path
    assert_redirected_to first_run_path

    get new_session_path
    assert_redirected_to first_run_path
  end

  test "create sets the password and signs in" do
    post first_run_path, params: { user: { password: "secret123", password_confirmation: "secret123" } }

    assert_redirected_to root_path
    assert cookies[:session_id].present?
    assert User.first.authenticate("secret123")
  end

  test "create with mismatched confirmation" do
    post first_run_path, params: { user: { password: "secret123", password_confirmation: "other" } }

    assert_response :unprocessable_entity
    assert_not User.exists?
  end

  test "cannot run twice" do
    User.create!(password: "secret123")

    get first_run_path
    assert_redirected_to root_path

    assert_no_difference -> { User.count } do
      post first_run_path, params: { user: { password: "x", password_confirmation: "x" } }
    end
  end
end
