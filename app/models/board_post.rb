class BoardPost < ApplicationRecord
  CATEGORIES = %w[discussion question recommendation for_sale free lost_found].freeze
  CATEGORY_LABELS = {
    "discussion" => "Discussion",
    "question" => "Question",
    "recommendation" => "Recommendation",
    "for_sale" => "For Sale",
    "free" => "Free / Giveaway",
    "lost_found" => "Lost & Found"
  }.freeze

  belongs_to :building
  belongs_to :user
  has_many :board_comments, dependent: :destroy

  validates :title, presence: true, length: { minimum: 3, maximum: 120 }
  validates :body, presence: true, length: { minimum: 5 }
  validates :category, presence: true, inclusion: { in: CATEGORIES }

  scope :ordered, -> { order(pinned: :desc, created_at: :desc) }
  scope :for_buildings, ->(ids) { where(building_id: ids) }

  def pinned?
    pinned
  end

  def editable_by?(user)
    user.present? && (user.staff? || user_id == user.id)
  end

  def category_label
    I18n.t("enums.board_post.category.#{category}", default: CATEGORY_LABELS.fetch(category, category.to_s.titleize))
  end
end
