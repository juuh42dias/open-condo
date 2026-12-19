require "test_helper"

class NoticePublishedJobTest < ActiveSupport::TestCase
  test "notifies building residents and owners when a scheduled notice goes live" do
    notice = Notice.create!(user: users(:admin), building: buildings(:one), title: "Scheduled notice",
                            content: "This notice was scheduled for publication.", priority: "medium",
                            published_at: 1.minute.ago, expires_at: 1.day.from_now)

    assert_difference -> { users(:resident).notifications.count }, 1 do
      NoticePublishedJob.perform_now(notice.id)
    end
  end
end
