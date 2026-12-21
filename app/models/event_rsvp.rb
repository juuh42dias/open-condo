class EventRsvp < ApplicationRecord
  STATUSES = %w[going maybe not_going].freeze

  belongs_to :event
  belongs_to :user

  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :user_id, uniqueness: { scope: :event_id, message: :already_responded }
  validate :capacity_not_exceeded, if: -> { status == "going" }

  scope :going, -> { where(status: "going") }

  def status_label
    I18n.t("enums.event_rsvp.status.#{status}", default: status.to_s.humanize)
  end

  private

  def capacity_not_exceeded
    return unless event&.full?
    return if persisted? && status_was == "going"

    errors.add(:base, :event_at_capacity)
  end
end
