class Document < ApplicationRecord
  CATEGORIES = %w[bylaws meeting_minutes financials forms policies guides other].freeze

  belongs_to :building, optional: true
  belongs_to :user
  has_one_attached :file

  validates :title, presence: true, length: { minimum: 3, maximum: 140 }
  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :published_at, presence: true
  validate :file_or_link_present

  scope :ordered, -> { order(published_at: :desc, created_at: :desc) }
  scope :published, -> { where("published_at <= ?", Time.current) }
  scope :for_buildings, ->(ids) { where(building_id: ids) }
  scope :visible_to, lambda { |user|
    if user.staff?
      all
    else
      buildings = user.units.select(:building_id)
      published.where(building_id: nil).or(published.where(building_id: buildings))
    end
  }

  def accessible_by?(user)
    return false unless user
    return true if user.staff?
    return false unless published_at.present? && published_at <= Time.current

    building_id.nil? || user.units.exists?(building_id: building_id)
  end

  def published?
    published_at.present? && published_at <= Time.current
  end

  def category_label
    I18n.t("enums.document.category.#{category}", default: category.to_s.tr("_", " ").titleize)
  end

  def file_name
    return file.filename.to_s if file.attached?

    if external_url.present?
      URI.parse(external_url).host.to_s.presence || external_url
    else
      I18n.t("common.no_file")
    end
  rescue URI::InvalidURIError
    external_url.presence || I18n.t("common.no_file")
  end

  def file_kind
    return file.content_type.to_s.split("/").last.to_s.upcase if file.attached?

    "LINK"
  end

  def attachment_label
    file.attached? ? file_name : I18n.t("common.external_link")
  end

  private

  def file_or_link_present
    return if file.attached? || external_url.present?

    errors.add(:base, :file_or_link_required)
  end
end
