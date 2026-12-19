require "test_helper"

class NotificationTest < ActiveSupport::TestCase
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
end
