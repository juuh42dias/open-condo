class NotificationsController < ApplicationController
  # Rails 8 built-in rate limiting for the polling endpoint used by the PWA.
  rate_limit to: 120, within: 1.minute, only: :feed

  before_action :set_notification, only: %i[mark_read]

  def index
    @notifications = current_user.notifications.recent
    @unread_count = current_user.notifications.unread.count
  end

  def mark_read
    @notification.mark_read!

    respond_to do |format|
      format.html { redirect_to safe_redirect_target, notice: t("flash.notifications.marked_read") }
      format.json { render json: { unread_count: current_user.notifications.unread.count } }
    end
  end

  def mark_all_read
    current_user.notifications.unread.update_all(read_at: Time.current)
    Notification.broadcast_unread_count_to(current_user)
    redirect_to notifications_path, notice: t("flash.notifications.all_marked_read"), status: :see_other
  end

  # Lightweight JSON endpoint consumed by the PWA for live badge updates and
  # optional browser notifications while the app is open.
  def feed
    notifications = current_user.notifications.recent.limit(10)
    render json: {
      unread_count: current_user.notifications.unread.count,
      notifications: notifications.map do |notification|
        {
          id: notification.id,
          title: notification.title,
          body: notification.body,
          link: notification.link,
          category: notification.category,
          read: notification.read?,
          created_at: notification.created_at.iso8601
        }
      end
    }
  end

  private

  def set_notification
    @notification = current_user.notifications.find(params[:id])
  end

  def safe_redirect_target
    target = params[:redirect_to].presence || @notification.link.presence || notifications_path
    target.start_with?("/") && !target.start_with?("//") ? target : notifications_path
  end
end
