require "test_helper"

class NotificationsFlowTest < ActionDispatch::IntegrationTest
  test "resident request reaches staff feed and badge, and marking it read clears the badge" do
    sign_in users(:resident)
    post maintenance_requests_path, params: {
      maintenance_request: {
        title: "Hall light out",
        description: "The hallway light on the second floor is out.",
        priority: "medium",
        category: "electrical",
        unit_id: units(:one).id
      }
    }
    assert_response :redirect

    sign_in users(:admin)
    get feed_notifications_path(format: :json)
    assert_response :success
    payload = JSON.parse(response.body)
    assert_equal 1, payload["unread_count"]
    item = payload["notifications"].first
    assert_includes item["title"], "Hall light out"
    assert_equal "maintenance", item["category"]
    assert_equal false, item["read"]

    get notifications_path
    assert_response :success
    assert_select "#notifications_badge", text: "1"
    assert_select "#user_menu_notifications_badge", text: "1"
    assert_select "#notifications_list .list-item", count: 1
    assert_select "#notifications_empty[hidden]"

    notification = users(:admin).notifications.last
    patch mark_read_notification_path(notification)
    follow_redirect!
    assert_select "#notifications_badge[hidden]", text: "0"
    assert_select "#user_menu_notifications_badge[hidden]", text: "0"

    get feed_notifications_path(format: :json)
    assert_equal 0, JSON.parse(response.body)["unread_count"]
  end

  test "notice published by staff notifies residents in their locale and appears in the feed" do
    users(:resident).update!(locale: "pt-BR")
    sign_in users(:admin)
    post notices_path, params: {
      notice: {
        title: "Water shutdown",
        content: "Water will be off tomorrow from 9am to noon.",
        priority: "high",
        building_id: buildings(:one).id,
        published_at: Time.current
      }
    }
    assert_response :redirect

    sign_in users(:resident)
    get feed_notifications_path(format: :json)
    assert_response :success
    payload = JSON.parse(response.body)
    assert_equal 1, payload["unread_count"]
    item = payload["notifications"].find { |n| n["category"] == "notice" }
    assert_not_nil item
    assert_includes item["title"], "Water shutdown"
    assert_match(/\ANovo aviso:/, item["title"])
  end
end
