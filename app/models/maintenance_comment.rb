class MaintenanceComment < ApplicationRecord
  belongs_to :maintenance_request
  belongs_to :user

  validates :body, presence: true, length: { minimum: 2, maximum: 2000 }

  scope :ordered, -> { order(created_at: :asc) }
  scope :visible_to, ->(user) { user&.staff? ? all : where(internal: false) }

  def internal?
    internal
  end

  def deletable_by?(user)
    user.present? && (user.admin? || user_id == user.id)
  end
end
