module Api
  module V1
    class StrengthTrainingExercisesController < Api::ApplicationController
      before_action :require_login, only: [ :create, :update ]

      def create
        require_at_least_one_exercise(params[:exercises])
        training_session = current_user.training_sessions.find(params[:training_session_id])
        require_strength_training_session(training_session)

        details = training_session.sport_details
        if details.exercises.any?
          raise ConflictError.new(
            detail: "Exercises already exist for this session",
            instance: request.path
          )
        end
        details.sync_exercises(create_exercises_params)
        details.save!

        render json: details.exercises,
               each_serializer: StrengthTrainingExerciseSerializer,
               status: :created,
               root: :exercises
      rescue ActiveRecord::RecordInvalid => error
        raise ValidationError.new(
          detail: error.record.errors.full_messages.to_sentence,
          instance: request.path,
          errors: error.record.errors.map do |e|
            {
              detail: e.message.capitalize,
              pointer: "#/#{e.attribute.to_s.tr('.', '/')}"
            }
          end
        )
      end

      def update
        require_at_least_one_exercise(params[:exercises])
        training_session = current_user.training_sessions.find(params[:training_session_id])
        require_strength_training_session(training_session)

        details = training_session.sport_details
        details.sync_exercises(update_exercises_params)
        details.save!

        render json: details.exercises,
               each_serializer: StrengthTrainingExerciseSerializer,
               status: :ok,
               root: :exercises
      rescue ActiveRecord::RecordInvalid => error
        raise ValidationError.new(
          detail: error.record.errors.full_messages.to_sentence,
          instance: request.path,
          errors: error.record.errors.map do |e|
            {
              detail: e.message.capitalize,
              pointer: "#/#{e.attribute.to_s.tr('.', '/')}"
            }
          end
        )
      end

      private

      def require_at_least_one_exercise(params)
        raise ActionController::BadRequest, "At least one exercise is required" if params.blank?
      end

      def require_strength_training_session(training_session)
        unless training_session.sport_details_type == "StrengthTrainingSession"
          raise ActionController::BadRequest, "Strength training session is required"
        end
      end

      def create_exercises_params
        params.expect(
          exercises: [ [
            :id,
            :name,
            :sets,
            :reps,
            :weight,
            :weight_unit,
            :bodyweight,
            :position
          ] ]
        )
      end

      def update_exercises_params
        params.expect(
          exercises: [ [
            :id,
            :name,
            :sets,
            :reps,
            :weight,
            :weight_unit,
            :bodyweight,
            :position
          ] ]
        )
      end
    end
  end
end
