class Notification < ApplicationRecord
  CATEGORIES = %w[general maintenance payment visitor package reservation notice poll violation event document board vehicle].freeze

  belongs_to :user

  validates :title, presence: true, length: { maximum: 160 }
  validates :category, presence: true, inclusion: { in: CATEGORIES }

  before_validation :normalize_category
  after_create_commit :broadcast_to_user
  after_update_commit :broadcast_badge, if: :saved_change_to_read_at?

  scope :unread, -> { where(read_at: nil) }
  scope :read, -> { where.not(read_at: nil) }
  scope :recent, -> { order(created_at: :desc) }
  scope :for_user, ->(user) { where(user: user) }

  def read?
    read_at.present?
  end

  def unread?
    !read?
  end

  def mark_read!
    update!(read_at: Time.current) unless read?
  end

  def category_label
    I18n.t("enums.notification.category.#{category}", default: category.to_s.titleize)
  end

  # Convenience creator used by controllers/services when domain events happen.
  def self.notify(user:, title:, body: nil, link: nil, category: "general")
    return nil unless user

    create!(
      user: user,
      title: title.to_s.truncate(160),
      body: body,
      link: link,
      category: CATEGORIES.include?(category.to_s) ? category.to_s : "general"
    )
  end

  def self.notify_many(users, **attrs)
    Array(users).compact.uniq.map { |user| notify(user: user, **attrs) }
  end

  # Creates a notification in the recipient's preferred language.
  def self.notify_localized(user:, title_key:, body_key: nil, link: nil, category: "general", **vars)
    return nil unless user

    I18n.with_locale(user.locale.presence || I18n.default_locale) do
      title = I18n.t(title_key, **vars)
      body = body_key.present? ? I18n.t(body_key, **vars) : nil
      notify(user: user, title: title, body: body, link: link, category: category)
    end
  end

  def self.notify_many_localized(users, **attrs)
    Array(users).compact.uniq.map { |user| notify_localized(user: user, **attrs) }
  end

  # Pushes the current unread count to every open tab, updating the topbar bell
  # badge and the account-menu counter. Also used after bulk read updates.
  def self.broadcast_unread_count_to(user)
    count = user.notifications.unread.count
    [
      [ "notifications_badge", "notifications/badge" ],
      [ "user_menu_notifications_badge", "notifications/menu_badge" ]
    ].each do |target, partial|
      Turbo::StreamsChannel.broadcast_replace_to [user, :notifications],
                                                 target: target,
                                                 partial: partial,
                                                 locals: { count: count }
    end
  rescue StandardError => error
    # Real-time delivery is best-effort; the polling feed remains the source of truth.
    Rails.error.report(error, handled: true)
  end

  private

  def normalize_category
    self.category = "general" if category.blank?
    self.category = category.to_s
  end

  # Live-update the bell badge and notification list over Action Cable / Solid Cable.
  def broadcast_to_user
    broadcast_badge
    broadcast_remove_to [user, :notifications], target: "notifications_empty"
    broadcast_prepend_to [user, :notifications],
                         target: "notifications_list",
                         partial: "notifications/notification",
                         locals: { notification: self }
  rescue StandardError => error
    Rails.error.report(error, handled: true)
  end

  def broadcast_badge
    self.class.broadcast_unread_count_to(user)
  end
end
