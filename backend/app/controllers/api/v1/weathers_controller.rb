module Api
  module V1
    class WeathersController < Api::ApplicationController
      before_action :require_login, only: [ :create, :update ]

      def create
        training_session = current_user.training_sessions.find(params[:training_session_id])
        if create_weather_params[:temperature].blank? && create_weather_params[:humidity].blank? && create_weather_params[:conditions].to_s.strip.blank?
          head :no_content
        else
          weather = training_session.create_weather!(create_weather_params)
          render json: weather, serializer: WeatherSerializer, status: :created
        end
      end

      def update
        training_session = current_user.training_sessions.find(params[:training_session_id])
        weather = training_session.weather
        raise ActiveRecord::RecordNotFound if weather.nil?

        weather.assign_attributes(update_weather_params)

        if weather.temperature.blank? && weather.humidity.blank? && weather.conditions.to_s.strip.blank?
          weather.destroy!
          head :no_content
        else
          weather.save!
          render json: weather, serializer: WeatherSerializer, status: :ok
        end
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
