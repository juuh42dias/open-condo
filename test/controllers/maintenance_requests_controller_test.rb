require "test_helper"

class MaintenanceRequestsControllerTest < ActionDispatch::IntegrationTest
  test "resident lists own requests" do
    sign_in users(:resident)
    get maintenance_requests_path
    assert_response :success
  end

  test "resident views request" do
    sign_in users(:resident)
    get maintenance_request_path(maintenance_requests(:one))
    assert_response :success
  end

  test "resident can add a comment" do
    sign_in users(:resident)
    assert_difference("MaintenanceComment.count", 1) do
      post maintenance_request_maintenance_comments_path(maintenance_requests(:one)),
           params: { maintenance_comment: { body: "Any update on this?" } }
    end
    assert_redirected_to maintenance_request_path(maintenance_requests(:one))
  end

  test "resident cannot see internal staff notes" do
    sign_in users(:resident)
    MaintenanceComment.create!(maintenance_request: maintenance_requests(:one), user: users(:admin),
                               body: "Internal vendor note for staff only", internal: true)
    get maintenance_request_path(maintenance_requests(:one))
    assert_response :success
    assert_no_match "Internal vendor note for staff only", response.body
  end

  test "staff starting request notifies resident" do
    sign_in users(:admin)
    assert_difference -> { users(:resident).notifications.count }, 1 do
      patch start_maintenance_request_path(maintenance_requests(:one))
    end
    assert_redirected_to maintenance_request_path(maintenance_requests(:one))
  end
end
