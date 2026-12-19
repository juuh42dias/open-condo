require "test_helper"

class VisitorsControllerTest < ActionDispatch::IntegrationTest
  test "resident lists and views visitors" do
    sign_in users(:resident)
    get visitors_path
    assert_response :success
    get visitor_path(visitors(:one))
    assert_response :success
  end

  test "staff approving visitor notifies host" do
    sign_in users(:admin)
    assert_difference -> { users(:resident).notifications.count }, 1 do
      patch approve_visitor_path(visitors(:two))
    end
    assert_redirected_to visitor_path(visitors(:two))
    assert visitors(:two).reload.approved?
  end
end
