require 'rails_helper'

RSpec.describe "Weather Conditions", type: :request do
  let(:user) { create(:user, :activated) }
  let(:training_session) { create(:training_session, user: user) }

  # create weather conditions
  describe "POST /api/v1/training_sessions/:training_session_id/weather-conditions" do
    context "when not logged in" do
      it "does not create a new weather condition and returns a 401 Unauthorized error" do
        expect {
          post api_v1_training_session_weather_conditions_path(training_session), params: { weather_conditions: { temperature: 20, temperature_unit: "C", humidity: 50, conditions: "sunny" } }
        }.not_to change(TrainingSessionWeather, :count)
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when logged in" do
      let(:auth_headers) { { "Authorization" => "Bearer #{access_token}" } }
      let(:access_token) do
        post api_v1_login_path, params: { email: user.email, password: user.password }
        response.parsed_body["access_token"]
      end

      context "with an invalid training session id" do
        it "does not create a new weather condition and returns a 404 Not Found error" do
          expect {
            post api_v1_training_session_weather_conditions_path(999999999), params: {
              weather_conditions: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(TrainingSessionWeather, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with missing weather_conditions param" do
        it "does not create a new weather condition and returns a 400 Bad Request error" do
          expect {
            post api_v1_training_session_weather_conditions_path(training_session),
              params: { conditions: { 
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(TrainingSessionWeather, :count)
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "with an invalid weather conditions param" do
        it "does not create a new weather condition and returns a 422 Unprocessable Content error" do
          expect {
            post api_v1_training_session_weather_conditions_path(training_session), params: {
              weather_conditions: {
                temperature: 20.22,
                temperature_unit: "C",
                humidity: 101,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(TrainingSessionWeather, :count)
          expect(response).to have_http_status(:unprocessable_content)
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must be less than or equal to 100",
            "pointer" => "#/training_session_weather/humidity"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must have at most one decimal place",
            "pointer" => "#/training_session_weather/temperature"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Is not included in the list",
            "pointer" => "#/training_session_weather/temperature_unit"
          )
        end
      end

      it "creates a new weather condition" do
        expect {
          post api_v1_training_session_weather_conditions_path(training_session), params: {
            weather_conditions: {
              temperature: 20,
              temperature_unit: "c",
              humidity: 50,
              conditions: "sunny"
            } },
            headers: auth_headers
        }.to change(TrainingSessionWeather, :count).by(1)
          expect(response).to have_http_status(:created)
          expect(response.parsed_body["weather_conditions"]["temperature"]).to eq(20)
          expect(response.parsed_body["weather_conditions"]["temperature_unit"]).to eq("c")
          expect(response.parsed_body["weather_conditions"]["humidity"]).to eq(50)
          expect(response.parsed_body["weather_conditions"]["conditions"]).to eq("sunny")
      end
    end
  end
end