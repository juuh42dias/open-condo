class Vehicle < ApplicationRecord
  TYPES = %w[car motorcycle bicycle other].freeze
  PERMIT_STATUSES = %w[pending approved rejected expired].freeze

  belongs_to :unit
  belongs_to :user
  has_one :building, through: :unit

  # Rails 7.1+ normalizes API keeps plates consistent at the model layer.
  normalizes :license_plate, with: ->(plate) { plate.to_s.strip.upcase }

  validates :make, presence: true
  validates :model, presence: true
  validates :color, presence: true
  validates :license_plate, presence: true, uniqueness: { case_sensitive: false }
  validates :vehicle_type, presence: true, inclusion: { in: TYPES }
  validates :permit_status, presence: true, inclusion: { in: PERMIT_STATUSES }

  scope :ordered, -> { order(created_at: :desc) }
  scope :for_units, ->(ids) { where(unit_id: ids) }
  scope :active_permits, -> { where(permit_status: "approved") }

  def pending?
    permit_status == "pending"
  end

  def approved?
    permit_status == "approved"
  end

  def expired?
    permit_expires_on.present? && permit_expires_on < Date.current
  end

  def approve!(spot: nil)
    update!(
      permit_status: "approved",
      permit_expires_on: 1.year.from_now.to_date,
      parking_spot: spot.presence || parking_spot
    )
  end

  def reject!
    update!(permit_status: "rejected")
  end

  def status_label
    return "Expired" if approved? && expired?
    return "Pending" if pending?

    permit_status.to_s.titleize
  end

  def vehicle_type_label
    vehicle_type.to_s.titleize
  end

  def description
    [color, make, model].compact_blank.join(" ")
  end
end
