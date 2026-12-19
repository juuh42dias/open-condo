class BoardComment < ApplicationRecord
  belongs_to :board_post, counter_cache: true
  belongs_to :user

  validates :body, presence: true, length: { minimum: 2 }

  scope :ordered, -> { order(created_at: :asc) }

  def deletable_by?(user)
    user.present? && (user.staff? || user_id == user.id)
  end
end
