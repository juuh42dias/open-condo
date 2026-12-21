class Event < ApplicationRecord
  CATEGORIES = %w[community meeting social workshop fitness seasonal other].freeze

  belongs_to :building
  belongs_to :user
  has_many :event_rsvps, dependent: :destroy
  has_many :attendees, through: :event_rsvps, source: :user

  validates :title, presence: true, length: { minimum: 3, maximum: 140 }
  validates :starts_at, presence: true
  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :capacity, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validate :ends_at_after_starts_at

  scope :ordered, -> { order(:starts_at) }
  scope :upcoming, -> { where("starts_at >= ?", Time.current).order(:starts_at) }
  scope :past, -> { where("starts_at < ?", Time.current).order(starts_at: :desc) }
  scope :for_buildings, ->(ids) { where(building_id: ids) }

  def past?
    starts_at.present? && starts_at < Time.current
  end

  def upcoming?
    !past?
  end

  def going_count
    event_rsvps.where(status: "going").count
  end

  def maybe_count
    event_rsvps.where(status: "maybe").count
  end

  def full?
    capacity.present? && going_count >= capacity
  end

  def spots_left
    return nil if capacity.blank?

    [capacity - going_count, 0].max
  end

  def rsvp_for(user)
    event_rsvps.find_by(user_id: user.id)
  end

  def category_label
    I18n.t("enums.event.category.#{category}", default: category.to_s.titleize)
  end

  def when_label
    return "—" unless starts_at

    if ends_at.present?
      "#{I18n.l(starts_at, format: :long)} – #{I18n.l(ends_at, format: :time_only)}"
    else
      I18n.l(starts_at, format: :long)
    end
  end

  private

  def ends_at_after_starts_at
    return unless starts_at && ends_at
    return if ends_at > starts_at

    errors.add(:ends_at, :after_start_time)
  end
end
