class DifficultyMultiplier < ApplicationRecord
  validates :difficulty, presence: true, inclusion: { in: Cryptic.difficulties.keys }, uniqueness: true
  validates :multiplier, presence: true,
                         numericality: { greater_than: 0, less_than_or_equal_to: 5 }

  # Lo usa el ScoreCalculator de Salvador
  def self.value_for(difficulty)
    find_by!(difficulty: difficulty).multiplier
  end
end
