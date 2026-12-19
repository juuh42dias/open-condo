require "test_helper"

class NoticesControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "resident can list and read notices" do
    sign_in users(:resident)
    get notices_path
    assert_response :success
    get notice_path(notices(:one))
    assert_response :success
  end

  test "staff publishing notice notifies building residents" do
    sign_in users(:admin)
    assert_difference -> { users(:resident).notifications.count }, 1 do
      post notices_path, params: {
        notice: { title: "Water shutdown", content: "Water will be off tomorrow from 9am to noon.",
                  priority: "high", building_id: buildings(:one).id, published_at: Time.current }
      }
    end
    assert_response :redirect
  end

  test "staff scheduling a future notice enqueues the publication job" do
    sign_in users(:admin)
    assert_enqueued_with(job: NoticePublishedJob) do
      post notices_path, params: {
        notice: { title: "Future notice", content: "This will publish later in the month.",
                  priority: "low", building_id: buildings(:one).id, published_at: 2.days.from_now }
      }
    end
  end
end
