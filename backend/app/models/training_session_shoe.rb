class TrainingSessionShoe < ApplicationRecord
  include DistanceValidatable

  belongs_to :training_session
  belongs_to :running_shoe

  validates :running_shoe_id, uniqueness: { scope: :training_session_id }
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 1 }, uniqueness: { scope: :training_session_id }
end
