class TrainingSessionForm
  SESSION_ATTRIBUTES = %i[session_date session_time duration_seconds location_type notes].freeze

  SPORT_CLASSES = {
    "running" => RunningTrainingSession,
    "cross_training" => CrossTrainingSession,
    "strength_training" => StrengthTrainingSession
  }.freeze

  def initialize(training_session, attributes)
    @training_session = training_session
    @attributes = attributes
  end

  def save
    sport_details_attributes = attributes[:sport_details]
    raise ActionController::ParameterMissing, :sport_details if training_session.new_record? && sport_details_attributes.nil?

    if training_session.new_record?
      assign_create(sport_details_attributes)
    else
      assign_update(sport_details_attributes)
    end

    training_session.save!
    training_session
  end

  private

  attr_reader :training_session, :attributes

  def assign_create(sport_details_attributes)
    training_session.assign_attributes(session_attributes(include_id: true))

    kind = attributes.dig(:sport_details, :kind)
    sport_class = SPORT_CLASSES[kind]
    if sport_class.nil?
      training_session.errors.add(:"sport_details/kind", "Unknown sport kind: #{kind}")
      raise ActiveRecord::RecordInvalid, training_session
    end

    details = sport_class.new(id: attributes.dig(:sport_details, :id))
    training_session.sport_details = details
    details.training_session = training_session
  end

  def assign_update(sport_details_attributes)
    training_session.assign_attributes(session_attributes(include_id: false))
  end

  def session_attributes(include_id:)
    keys = include_id ? [ :id, *SESSION_ATTRIBUTES ] : SESSION_ATTRIBUTES
    attributes.slice(*keys)
  end
end
