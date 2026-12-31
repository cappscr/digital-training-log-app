class TrainingSessionShoeSerializer < ActiveModel::Serializer
  attributes :id, :running_shoe_id, :distance, :distance_unit, :position

  def distance
    object.distance&.to_f
  end
end
