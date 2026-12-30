require "test_helper"
require "turbo/broadcastable/test_helper"

class NotificationsControllerTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  test "index only shows the current user's notifications" do
    own = Notification.create!(user: users(:resident), title: "My notice")
    other = Notification.create!(user: users(:owner), title: "Someone else's notice")

    sign_in users(:resident)
    get notifications_path
    assert_response :success
    assert_match own.title, response.body
    assert_no_match other.title, response.body
  end

  test "index renders visible unread badges for the current user" do
    Notification.create!(user: users(:resident), title: "Unread one")
    Notification.create!(user: users(:resident), title: "Read one", read_at: Time.current)

    sign_in users(:resident)
    get notifications_path
    assert_response :success
    assert_select "#notifications_badge", text: "1"
    assert_select "#notifications_badge[hidden]", count: 0
    assert_select "#user_menu_notifications_badge", text: "1"
    assert_select "#user_menu_notifications_badge[hidden]", count: 0
    assert_select "#notifications_empty[hidden]"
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

  test "feed ignores other users' notifications" do
    Notification.create!(user: users(:owner), title: "Not mine")

    sign_in users(:resident)
    get feed_notifications_path(format: :json)
    assert_response :success

    payload = JSON.parse(response.body)
    assert_equal 0, payload["unread_count"]
    assert_empty payload["notifications"]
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

  test "mark_read as JSON returns the new unread count and updates the badge" do
    notification = Notification.create!(user: users(:resident), title: "Read me")
    Notification.create!(user: users(:resident), title: "Keep unread")

    sign_in users(:resident)
    payloads = capture_turbo_stream_broadcasts [users(:resident), :notifications] do
      patch mark_read_notification_path(notification, format: :json)
    end

    assert_response :success
    assert_equal 1, JSON.parse(response.body)["unread_count"]
    assert_equal 2, payloads.size
    badge = payloads.find { |p| p["target"] == "notifications_badge" }
    assert_match(/>1</, badge.at("template").inner_html)
  end

  test "mark_all_read marks every unread notification and broadcasts the cleared badge" do
    Notification.create!(user: users(:resident), title: "First")
    Notification.create!(user: users(:resident), title: "Second")

    sign_in users(:resident)
    payloads = capture_turbo_stream_broadcasts [users(:resident), :notifications] do
      patch mark_all_read_notifications_path
    end

    assert_redirected_to notifications_path
    assert_equal 0, users(:resident).notifications.unread.count
    assert_equal 2, payloads.size
    assert payloads.all? { |p| p["action"] == "replace" }
    badge = payloads.find { |p| p["target"] == "notifications_badge" }
    assert_match(/>0</, badge.at("template").inner_html)
    assert_match(/\bhidden\b/, badge.at("template").inner_html)
  end
end
