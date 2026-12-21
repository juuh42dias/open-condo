class Notification < ApplicationRecord
  CATEGORIES = %w[general maintenance payment visitor package reservation notice poll violation event document board vehicle].freeze

  belongs_to :user

  validates :title, presence: true, length: { maximum: 160 }
  validates :category, presence: true, inclusion: { in: CATEGORIES }

  before_validation :normalize_category
  after_create_commit :broadcast_to_user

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
      title: title,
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

  private

  def normalize_category
    self.category = "general" if category.blank?
    self.category = category.to_s
  end

  # Live-update the bell badge and notification list over Action Cable / Solid Cable.
  def broadcast_to_user
    broadcast_replace_to [user, :notifications],
                         target: "notifications_badge",
                         partial: "notifications/badge",
                         locals: { count: user.notifications.unread.count }
    broadcast_remove_to [user, :notifications], target: "notifications_empty"
    broadcast_prepend_to [user, :notifications],
                         target: "notifications_list",
                         partial: "notifications/notification",
                         locals: { notification: self }
  rescue StandardError
    # Real-time delivery is best-effort; the polling feed remains the source of truth.
  end
end
