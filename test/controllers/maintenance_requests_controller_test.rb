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

  test "staff creating a request for a unit assigns and notifies the unit resident" do
    sign_in users(:admin)

    assert_difference -> { MaintenanceRequest.count }, 1 do
      assert_difference -> { users(:resident).notifications.count }, 1 do
        assert_difference -> { users(:manager).notifications.count }, 1 do
          post maintenance_requests_path, params: {
            maintenance_request: {
              title: "Broken intercom",
              description: "The lobby intercom is not ringing in the units.",
              priority: "high",
              category: "electrical",
              unit_id: units(:one).id
            }
          }
        end
      end
    end

    request = MaintenanceRequest.last
    assert_redirected_to maintenance_request_path(request)
    assert_equal users(:resident), request.user
    assert_equal 0, users(:admin).notifications.count
    resident_notification = users(:resident).notifications.last
    assert_equal "maintenance", resident_notification.category
    assert_includes resident_notification.title, "Broken intercom"
    assert_equal maintenance_request_path(request), resident_notification.link

    assert_difference -> { users(:resident).notifications.count }, 1 do
      patch start_maintenance_request_path(request)
    end
  end

  test "resident creating a request notifies staff but not themselves" do
    sign_in users(:resident)

    assert_difference -> { users(:resident).notifications.count }, 0 do
      assert_difference -> { users(:admin).notifications.count }, 1 do
        assert_difference -> { users(:manager).notifications.count }, 1 do
          post maintenance_requests_path, params: {
            maintenance_request: {
              title: "Leaking pipe",
              description: "Water is dripping under the kitchen sink.",
              priority: "medium",
              category: "plumbing",
              unit_id: units(:one).id
            }
          }
        end
      end
    end

    assert_equal users(:resident), MaintenanceRequest.last.user
  end

  test "staff creating a request for an unassigned unit keeps staff as requester" do
    empty_unit = Unit.create!(building: buildings(:one), unit_number: "999", unit_type: "apartment",
                              bedrooms: 1, bathrooms: 1, area: 40, status: "available")
    sign_in users(:admin)

    assert_difference -> { users(:manager).notifications.count }, 1 do
      post maintenance_requests_path, params: {
        maintenance_request: {
          title: "Loose railing",
          description: "The stair railing on the third floor is loose.",
          priority: "medium",
          category: "structural",
          unit_id: empty_unit.id
        }
      }
    end

    assert_equal users(:admin), MaintenanceRequest.last.user
    assert_equal 0, users(:admin).notifications.count
  end
end
