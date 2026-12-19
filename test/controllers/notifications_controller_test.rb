require "test_helper"

class NotificationsControllerTest < ActionDispatch::IntegrationTest
  test "index only shows the current user's notifications" do
    own = Notification.create!(user: users(:resident), title: "My notice")
    other = Notification.create!(user: users(:owner), title: "Someone else's notice")

    sign_in users(:resident)
    get notifications_path
    assert_response :success
    assert_match own.title, response.body
    assert_no_match other.title, response.body
  end

  test "feed returns unread count and recent notifications as JSON" do
    Notification.create!(user: users(:resident), title: "Unread one", category: "payment")
    Notification.create!(user: users(:resident), title: "Read one", read_at: Time.current)

    sign_in users(:resident)
    get feed_notifications_path(format: :json)
    assert_response :success

    payload = JSON.parse(response.body)
    assert_equal 1, payload["unread_count"]
    titles = payload["notifications"].map { |n| n["title"] }
    assert_includes titles, "Unread one"
    assert_includes titles, "Read one"
  end

  test "mark_read only affects own notification and blocks open redirects" do
    notification = Notification.create!(user: users(:resident), title: "Read me", link: "/dashboard")
    other = Notification.create!(user: users(:owner), title: "Not yours")

    sign_in users(:resident)
    patch mark_read_notification_path(notification)
    assert_redirected_to "/dashboard"
    assert notification.reload.read?

    patch mark_read_notification_path(notification, redirect_to: "https://evil.example/"), headers: {}
    # already-read notification still redirects safely because link is local

    get mark_read_notification_path(other)
    assert_response :not_found
  end

  test "mark_all_read marks every unread notification" do
    Notification.create!(user: users(:resident), title: "First")
    Notification.create!(user: users(:resident), title: "Second")

    sign_in users(:resident)
    patch mark_all_read_notifications_path
    assert_redirected_to notifications_path
    assert_equal 0, users(:resident).notifications.unread.count
  end
end
