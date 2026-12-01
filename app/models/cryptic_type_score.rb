class CrypticTypeScore < ApplicationRecord
  validates :kind, presence: true, inclusion: { in: Cryptic.kinds.keys }, uniqueness: true
  validates :points, presence: true,
                     numericality: { only_integer: true, greater_than_or_equal_to: 10, less_than_or_equal_to: 1000 }
  scope :ordered, -> { in_order_of(:kind, Cryptic.kinds.keys) }

  # Lo usa el ScoreCalculator de Salvador
  def self.points_for(kind)
    find_by!(kind: kind).points
  end
end
