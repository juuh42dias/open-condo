require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  test "requires sign in" do
    get dashboard_path
    assert_redirected_to new_user_session_path
  end

  test "resident sees dashboard" do
    sign_in users(:resident)
    get dashboard_path
    assert_response :success
    assert_match "Hello", response.body
  end

  test "staff sees dashboard" do
    sign_in users(:admin)
    get dashboard_path
    assert_response :success
    assert_match "Your community at a glance", response.body
  end
end
