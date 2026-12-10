module Api
  module V1
    class RunningShoesController < Api::ApplicationController
      before_action :require_login

      def index
        @running_shoes = current_user.running_shoes.order(created_at: :desc)
        render json: @running_shoes, each_serializer: RunningShoeSerializer
      end

      def create
        @running_shoe = current_user.running_shoes.create!(running_shoe_create_params)
        render json: @running_shoe, serializer: RunningShoeSerializer, status: :created
      end

      def show
        @running_shoe = current_user.running_shoes.find(params[:id])
        render json: @running_shoe, serializer: RunningShoeSerializer
      end

      def update
        @running_shoe = current_user.running_shoes.find(params[:id])
        return render json: { detail: "Running shoe is retired" }, status: :unprocessable_content if @running_shoe.retired?
        @running_shoe.update!(running_shoe_update_params)
        render json: @running_shoe, serializer: RunningShoeSerializer, status: :ok
      end

      def destroy
        @running_shoe = current_user.running_shoes.find(params[:id])
        @running_shoe.destroy!
        render json: { detail: "Running shoe deleted" }, status: :no_content
      end

      def retire
        @running_shoe = current_user.running_shoes.find(params[:id])
        return render_problem_detail(ValidationError.new(
          detail: "Running shoe is already retired",
          instance: request.path,
          errors: [ { detail: "Running shoe is already retired", pointer: "#/retirement" } ]
        )) if @running_shoe.retired?
        return render json: { errors: [ { pointer: "#/retirement/date_retired", detail: "Can't be blank" } ] }, status: :unprocessable_content if running_shoe_retire_params[:date_retired].blank?
      begin
        Date.iso8601(running_shoe_retire_params[:date_retired])
      rescue Date::Error
        raise ValidationError.new(
          detail: "Must be a valid date",
          instance: request.path,
          errors: [ { detail: "Must be a valid date", pointer: "#/retirement/date_retired" } ]
        )
      end
        @running_shoe.update!(running_shoe_retire_params)
        render json: @running_shoe, serializer: RunningShoeSerializer, status: :ok
      rescue ActiveRecord::RecordInvalid => error
        raise ValidationError.new(
        detail: error.record.errors.full_messages.to_sentence,
        instance: request.path,
        errors: error.record.errors.map { |e|
          { detail: e.message.capitalize, pointer: "#/retirement/#{e.attribute}" }
        }
      )
      end

      private

      def running_shoe_create_params
        params.expect(
          running_shoe: [
            :id,
            :brand,
            :model,
            :nickname,
            :date_first_used
          ]
        )
      end

      def running_shoe_update_params
        params.expect(
          running_shoe: [
            :brand,
            :model,
            :nickname,
            :date_first_used
          ]
        )
      end

      def running_shoe_retire_params
        params.expect(
          retirement: [
            :date_retired
          ]
        )
      end
    end
  end
end
