class NoticePublishedJob < ApplicationJob
  queue_as :default

  discard_on ActiveRecord::RecordNotFound

  def perform(notice_id)
    notice = Notice.find(notice_id)
    return unless notice.published_at <= Time.current
    return if notice.expired?

    Notification.notify_many_localized(
      User.residents_and_owners_of_building(notice.building_id),
      title_key: "notifications.notices.new_title",
      body_key: "notifications.notices.new_body",
      title: notice.title,
      body: notice.content.truncate(140),
      link: Rails.application.routes.url_helpers.notice_path(notice),
      category: "notice"
    )
  end
end
