class Expense < ApplicationRecord
  CATEGORIES = %w[maintenance utilities cleaning security insurance landscaping repairs administration amenities other].freeze
  STATUSES = %w[pending paid].freeze

  belongs_to :building
  belongs_to :user

  validates :description, presence: true, length: { minimum: 3 }
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :spent_on, presence: true
  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :status, presence: true, inclusion: { in: STATUSES }

  scope :ordered, -> { order(spent_on: :desc, created_at: :desc) }
  scope :paid, -> { where(status: "paid") }
  scope :pending, -> { where(status: "pending") }
  scope :for_buildings, ->(ids) { where(building_id: ids) }

  def pending?
    status == "pending"
  end

  def paid?
    status == "paid"
  end

  def category_label
    I18n.t("enums.expense.category.#{category}", default: category.to_s.tr("_", " ").titleize)
  end

  def status_label
    I18n.t("enums.expense.status.#{status}", default: status.to_s.capitalize)
  end

  def self.total(relation = all)
    relation.sum(:amount)
  end

  # Returns { "2026-12" => BigDecimal, ... } for the given relation.
  def self.monthly_totals(relation = all)
    relation.group(Arel.sql("TO_CHAR(spent_on, 'YYYY-MM')")).order(Arel.sql("TO_CHAR(spent_on, 'YYYY-MM')")).sum(:amount)
  end
end
