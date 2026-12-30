require "test_helper"
require "turbo/broadcastable/test_helper"

class NotificationTest < ActiveSupport::TestCase
  include Turbo::Broadcastable::TestHelper

  test "requires a title and valid category" do
    notification = Notification.new(user: users(:resident), title: "")
    assert_not notification.valid?

    notification.title = "Hello"
    notification.category = "bogus"
    assert_not notification.valid?

    notification.category = ""
    assert notification.valid?
    assert_equal "general", notification.category
  end

  test "mark_read flips read state" do
    notification = Notification.create!(user: users(:resident), title: "Unread item")
    assert notification.unread?
    assert_difference -> { users(:resident).notifications.unread.count }, -1 do
      notification.mark_read!
    end
    assert notification.reload.read?
  end

  test "notify creates notification for a user" do
    notification = Notification.notify(user: users(:resident), title: "Package ready", link: "/packages/1", category: "package")
    assert_equal "package", notification.category
    assert_equal "/packages/1", notification.link
  end

  test "notify truncates titles that exceed the 160 character limit" do
    notification = Notification.notify(user: users(:resident), title: "Long title " * 20)
    assert notification.persisted?
    assert_equal 160, notification.title.length
  end

  test "creating a notification broadcasts badge, menu badge, empty removal and list prepend" do
    payloads = capture_turbo_stream_broadcasts [users(:resident), :notifications] do
      Notification.create!(user: users(:resident), title: "Live update", body: "Body text", link: "/dashboard", category: "notice")
    end

    assert_equal 4, payloads.size
    badge = payloads.find { |p| p["action"] == "replace" && p["target"] == "notifications_badge" }
    menu_badge = payloads.find { |p| p["action"] == "replace" && p["target"] == "user_menu_notifications_badge" }
    remove = payloads.find { |p| p["action"] == "remove" && p["target"] == "notifications_empty" }
    prepend = payloads.find { |p| p["action"] == "prepend" && p["target"] == "notifications_list" }

    assert_not_nil badge
    assert_not_nil menu_badge
    assert_not_nil remove
    assert_not_nil prepend

    assert_match(/data-notifications-badge/, badge.at("template").inner_html)
    assert_match(/>1</, badge.at("template").inner_html)
    assert_no_match(/hidden/, badge.at("template").inner_html)
    assert_match(/user_menu_notifications_badge/, menu_badge.at("template").inner_html)
    assert_match(/Live update/, prepend.at("template").inner_html)
  end

  test "marking a notification read broadcasts the updated unread badge" do
    notification = Notification.create!(user: users(:resident), title: "Read me")

    payloads = capture_turbo_stream_broadcasts [users(:resident), :notifications] do
      notification.mark_read!
    end

    assert_equal 2, payloads.size
    assert payloads.all? { |p| p["action"] == "replace" }
    assert_equal [ "notifications_badge", "user_menu_notifications_badge" ], payloads.map { |p| p["target"] }.sort
    badge = payloads.find { |p| p["target"] == "notifications_badge" }
    assert_match(/>0</, badge.at("template").inner_html)
    assert_match(/\bhidden\b/, badge.at("template").inner_html)
  end

  test "broadcast failures do not fail notification creation" do
    channel = Turbo::StreamsChannel
    original_replace = channel.method(:broadcast_replace_to)
    original_prepend = channel.method(:broadcast_prepend_to)
    channel.define_singleton_method(:broadcast_replace_to) { |*_args, **_kwargs| raise "cable unavailable" }
    channel.define_singleton_method(:broadcast_prepend_to) { |*_args, **_kwargs| raise "cable unavailable" }

    notification = Notification.create!(user: users(:resident), title: "Still saved")
    assert notification.persisted?
  ensure
    channel.define_singleton_method(:broadcast_replace_to, original_replace)
    channel.define_singleton_method(:broadcast_prepend_to, original_prepend)
  end
end
