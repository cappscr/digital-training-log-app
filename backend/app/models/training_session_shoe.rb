class TrainingSessionShoe < ApplicationRecord
  include DistanceValidatable

  belongs_to :training_session, inverse_of: :shoes_used
  belongs_to :running_shoe

  validate :running_shoe_belongs_to_user
  validate :running_shoe_active_on_session_date
  validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 1 }

  private

  def running_shoe_belongs_to_user
    return if training_session.nil? || running_shoe.nil?
    return if running_shoe.user_id == training_session.user_id

    errors.add(:running_shoe_id, "must belong to the user")
  end

  def running_shoe_active_on_session_date
    return if training_session&.session_date.nil? || running_shoe&.date_retired.nil?
    return if running_shoe.date_retired >= training_session.session_date

    errors.add(:running_shoe_id, "must be active on the session date")
  end
end
