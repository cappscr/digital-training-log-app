class TrainingSession < ApplicationRecord
  belongs_to :user
  has_one :weather, dependent: :destroy, autosave: true
  delegated_type :sport_details, types: %w[
    RunningTrainingSession
    CrossTrainingSession
    StrengthTrainingSession
  ], dependent: :destroy, inverse_of: :training_session, autosave: true, validate: false
  has_many :shoes_used, class_name: "TrainingSessionShoe",
                        inverse_of: :training_session,
                        dependent: :destroy,
                        validate: false,
                        autosave: true
  has_many :shoes, through: :shoes_used, source: :running_shoe

  enum :location_type, { outdoor: "outdoor", indoor: "indoor" }

  validate :sport_details_must_be_valid
  validate :shoe_distances_fit_session
  validate :shoes_were_active_during_session
  validate :shoes_are_unique
  validate :shoes_must_be_valid, on: :sync_shoes
  validate :no_shoes_in_same_position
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

  # Syncs the shoes with the session.
  def sync_shoes(shoe_params)
    shoes_used.load
    incoming = Array(shoe_params)
    keep_ids = []

    incoming.each_with_index do |params, index|
      attrs = params.to_h.symbolize_keys.except(:training_session_id, :id)
      attrs[:position] = index + 1 if attrs[:position].blank?

      incoming_id = params.to_h.symbolize_keys[:id].presence
      shoe = shoes_used.target.find { |existing| existing.id == incoming_id } if incoming_id
      shoe ||= shoes_used.build(id: incoming_id)

      shoe.assign_attributes(attrs)
      shoe.training_session = self
      keep_ids << shoe.id
    end

    shoes_used.target.each do |shoe|
      next if keep_ids.include?(shoe.id)
      shoe.mark_for_destruction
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

  def shoes_were_active_during_session
    return if session_date.nil?

    conflict = active_shoes_used.any? do |shoe_used|
      retired_on = shoe_used.running_shoe&.date_retired
      retired_on.present? && retired_on < session_date
    end

    errors.add(:session_date, "is after a shoe's retirement date") if conflict
  end

  def active_shoes_used
    shoes_used.load unless shoes_used.loaded?
    shoes_used.target.reject(&:marked_for_destruction?)
  end

  def shoes_are_unique
    seen = Set.new

    active_shoes_used.each_with_index do |shoe_used, index|
      next if shoe_used.running_shoe_id.blank?
      next if seen.add?(shoe_used.running_shoe_id)

      errors.add(:"shoes/#{index}/running_shoe_id", "is already on this session")
    end
  end

  def no_shoes_in_same_position
    return if active_shoes_used.map(&:position).uniq.size == active_shoes_used.size

    errors.add(:shoes, "must have unique positions")
  end

  def shoes_must_be_valid
    active_shoes_used.each_with_index do |shoe_used, index|
      next if shoe_used.valid?

      shoe_used.errors.each do |error|
        errors.add(:"shoes/#{index}/#{error.attribute}", error.message)
      end
    end
  end
end
