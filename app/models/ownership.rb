class Ownership < ApplicationRecord
  belongs_to :owner
  belongs_to :unit

  validates :ownership_percentage, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 100 }
  validates :owner_id, uniqueness: { scope: :unit_id }

  validate :total_ownership_percentage_within_limit

  private

  def total_ownership_percentage_within_limit
    total = Ownership.where(unit: unit).where.not(id: id).sum(:ownership_percentage) + ownership_percentage
    errors.add(:ownership_percentage, :exceeds_total) if total > 100
  end
end
