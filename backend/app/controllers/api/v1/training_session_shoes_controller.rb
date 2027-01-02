module Api
  module V1
    class TrainingSessionShoesController < Api::ApplicationController
      before_action :require_login, only: [ :create, :update ]

      def create
        require_at_least_one_shoe(params[:shoes])
        training_session = current_user.training_sessions.find(params[:training_session_id])
        shoes_used = training_session.shoes_used
        if shoes_used.any?
          raise ConflictError.new(
            detail: "Shoes already exist for this session",
            instance: request.path
          )
        end
        training_session.sync_shoes(create_shoes_params)
        training_session.save!(context: :sync_shoes)

        render json: training_session.shoes_used,
               each_serializer: TrainingSessionShoeSerializer,
               status: :created,
               root: :shoes
      end

      def update
        training_session = current_user.training_sessions.find(params[:training_session_id])
        training_session.sync_shoes(update_shoes_params)
        training_session.save!(context: :sync_shoes)

        render json: training_session.shoes_used,
               each_serializer: TrainingSessionShoeSerializer,
               status: :ok,
               root: :shoes
      end

      private

      def render_record_invalid(error)
        render_problem_detail(
          ValidationError.new(
            detail: error.record.errors.full_messages.to_sentence,
            instance: request.path,
            errors: error.record.errors.map do |e|
              {
                detail: e.message.capitalize,
                pointer: "#/#{e.attribute.to_s.tr('.', '/')}"
              }
            end
          )
        )
      end

      def require_at_least_one_shoe(params)
        raise ActionController::BadRequest, "At least one shoe is required" if params.blank?
      end

      def create_shoes_params
        params.expect(
          shoes: [ [
            :running_shoe_id,
            :distance,
            :distance_unit,
            :position
          ] ]
        )
      end

      def update_shoes_params
        shoes = params[:shoes]
        return [] if shoes.is_a?(Array) && shoes.empty?

        params.expect(
          shoes: [ [
            :id,
            :running_shoe_id,
            :distance,
            :distance_unit,
            :position
          ] ]
        )
      end
    end
  end
end
