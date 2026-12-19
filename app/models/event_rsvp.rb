class EventRsvp < ApplicationRecord
  STATUSES = %w[going maybe not_going].freeze

  belongs_to :event
  belongs_to :user

  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :user_id, uniqueness: { scope: :event_id, message: "has already responded to this event" }
  validate :capacity_not_exceeded, if: -> { status == "going" }

  scope :going, -> { where(status: "going") }

  def status_label
    status == "not_going" ? "Can't go" : status.capitalize
  end

  private

  def capacity_not_exceeded
    return unless event&.full?
    return if persisted? && status_was == "going"

    errors.add(:base, "This event is at capacity.")
  end
end
