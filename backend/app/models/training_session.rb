class TrainingSession < ApplicationRecord
  belongs_to :user
  has_one :weather_conditions, class_name: "TrainingSessionWeather", dependent: :destroy, autosave: true
  delegated_type :sport_details, types: %w[
    RunningTrainingSession
    CrossTrainingSession
    StrengthTrainingSession
  ], dependent: :destroy, inverse_of: :training_session, autosave: true, validate: false
  has_many :shoes_used, class_name: "TrainingSessionShoe", dependent: :destroy, autosave: true
  has_many :shoes, through: :shoes_used, source: :running_shoe

  enum :location_type, { outdoor: "outdoor", indoor: "indoor" }

  validate :sport_details_must_be_valid
  validate :shoe_distances_fit_session
  validate :shoes_belong_to_user
  validate :shoes_were_active_during_session
  validates :session_date, presence: true
  validates :duration_seconds, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  def duration
    return nil unless duration_seconds

    hours, remainder = duration_seconds.divmod(3600)
    minutes, seconds = remainder.divmod(60)

    if hours > 0
      format("%d:%02d:%02d", hours, minutes, seconds)
    elsif minutes > 0
      format("%d:%02d", minutes, seconds)
    else
      format("%d", seconds)
    end
  end

  private

  def sport_details_must_be_valid
    return if sport_details.blank?
    return if sport_details.valid?

    sport_details.errors.each do |error|
      attribute =
        if error.attribute == :base
          :sport_details
        else
          :"sport_details/#{error.attribute}"
        end

      errors.add(attribute, error.message)
    end
  end

  def shoe_distances_fit_session
    rows = shoes_used.reject(&:marked_for_destruction?).select { |row| row.distance.present? }
    return if rows.empty?

    unless sport_details.respond_to?(:distance) && sport_details.distance.present?
      errors.add(:shoes_used, "cannot include a distance when the session has no distance")
      return
    end

    if rows.any? { |row| row.distance_unit != sport_details.distance_unit }
      errors.add(:shoes_used, "distance unit must match the session")
      return
    end

    return if rows.sum(&:distance) <= sport_details.distance

    errors.add(:shoes_used, "distance total cannot be greater than the session distance")
  end

  def shoes_belong_to_user
    shoes_used.each do |shoe_used|
      unless shoe_used.running_shoe.user == user
        errors.add(:shoes_used, "must belong to the user")
        return
      end
    end
  end

  def shoes_were_active_during_session
    shoes_used.each do |shoe_used|
      next if shoe_used.running_shoe.date_retired.blank?
      unless shoe_used.running_shoe.date_retired >= session_date
        errors.add(:shoes_used, "must be active during the session")
        return
      end
    end
  end
end
