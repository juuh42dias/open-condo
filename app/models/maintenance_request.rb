class MaintenanceRequest < ApplicationRecord
  CATEGORIES = %w[plumbing electrical hvac appliance structural cleaning elevator pest_control other].freeze
  PRIORITIES = %w[low medium high urgent].freeze
  STATUSES = %w[pending in_progress completed cancelled].freeze

  belongs_to :user
  belongs_to :unit
  belongs_to :assigned_to, class_name: "User", optional: true
  has_many :maintenance_comments, dependent: :destroy

  delegate :building, to: :unit

  validates :title, presence: true, length: { minimum: 3 }
  validates :description, presence: true, length: { minimum: 10 }
  validates :priority, presence: true, inclusion: { in: PRIORITIES }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :category, inclusion: { in: CATEGORIES }, allow_blank: true
  validates :estimated_cost, :actual_cost, numericality: { greater_than_or_equal_to: 0 }, allow_blank: true

  scope :ordered, -> { order(created_at: :desc) }
  scope :open_requests, -> { where(status: %w[pending in_progress]) }
  scope :pending, -> { where(status: "pending") }
  scope :in_progress, -> { where(status: "in_progress") }
  scope :completed, -> { where(status: "completed") }
  scope :by_priority, -> { order(Arel.sql("CASE priority WHEN 'urgent' THEN 1 WHEN 'high' THEN 2 WHEN 'medium' THEN 3 WHEN 'low' THEN 4 END")) }
  scope :for_user, ->(user) { where(user: user) }

  def completed?
    status == "completed"
  end

  def pending?
    status == "pending"
  end

  def in_progress?
    status == "in_progress"
  end

  def cancelled?
    status == "cancelled"
  end

  def open?
    pending? || in_progress?
  end

  def mark_in_progress!
    update!(status: "in_progress")
  end

  def mark_completed!
    update!(status: "completed", completed_at: Time.current)
  end

  def cancel!
    update!(status: "cancelled")
  end

  def category_label
    return I18n.t("common.general") if category.blank?

    I18n.t("enums.maintenance_request.category.#{category}", default: category.to_s.titleize)
  end

  def status_label
    I18n.t("enums.maintenance_request.status.#{status}", default: status.to_s.tr("_", " ").titleize)
  end

  def comments_for(user)
    maintenance_comments.visible_to(user).ordered.includes(:user)
  end

  def assigned?
    assigned_to.present? || vendor_name.present?
  end

  def assignment_label
    [assigned_to&.name, vendor_name].compact_blank.join(" · ").presence || I18n.t("common.unassigned")
  end
end
