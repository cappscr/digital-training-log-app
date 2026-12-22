module Api
  module V1
    class WeathersController < Api::ApplicationController
      before_action :require_login, only: [ :create, :update ]

      def create
        training_session = current_user.training_sessions.find(params[:training_session_id])
        weather = training_session.create_weather!(create_weather_params)
        render json: weather, serializer: TrainingSessionWeatherSerializer, status: :created
      end

      def update
        training_session = current_user.training_sessions.find(params[:training_session_id])
        weather = training_session.weather
        raise ActiveRecord::RecordNotFound if weather.nil?

        weather.update!(update_weather_params)
        render json: weather, serializer: TrainingSessionWeatherSerializer, status: :ok
      end

      private

      def create_weather_params
        params.expect(
          weather: [
            :id,
            :temperature,
            :temperature_unit,
            :humidity,
            :conditions
          ]
        )
      end

      def update_weather_params
        params.expect(
          weather: [
            :temperature,
            :temperature_unit,
            :humidity,
            :conditions
          ]
        )
      end
    end
  end
end
