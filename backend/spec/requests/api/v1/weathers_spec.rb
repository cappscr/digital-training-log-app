require 'rails_helper'

RSpec.describe "Weather Conditions", type: :request do
  let(:user) { create(:user, :activated) }
  let(:training_session) { create(:training_session, user: user) }

  # create weather conditions
  describe "POST /api/v1/training_sessions/:training_session_id/weather" do
    context "when not logged in" do
      it "does not create a new weather and returns a 401 Unauthorized error" do
        expect {
          post api_v1_training_session_weather_path(training_session), params: {
            weather: {
              temperature: 20,
              temperature_unit: "c",
              humidity: 50,
              conditions: "sunny"
            } }
        }.not_to change(Weather, :count)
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
        it "does not create a new weather and returns a 404 Not Found error" do
          expect {
            post api_v1_training_session_weather_path(999999999), params: {
              weather: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with a training session that is not owned by the user" do
        let(:other_user) { create(:user, :activated, email: "other@example.com") }
        let(:other_user_training_session) { create(:training_session, :strength_training, user: other_user) }
        it "does not create a new weather and returns a 404 Not Found error" do
          expect {
            post api_v1_training_session_weather_path(other_user_training_session), params: {
              weather: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } }, headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with an indoor training session" do
        let(:training_session) { create(:training_session, :indoor, user: user) }
        it "does not create a new weather and returns a 400 Bad Request error" do
          expect {
            post api_v1_training_session_weather_path(training_session), params: {
              weather: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:bad_request)
          expect(response.parsed_body["detail"]).to eq("Weather cannot be logged for indoor training sessions")
        end
      end

      context "with a weather already logged for the training session" do
        let!(:weather) { create(:weather, training_session: training_session) }
        it "does not create a new weather and returns a 409 Conflict error" do
          expect {
            post api_v1_training_session_weather_path(training_session), params: {
              weather: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:conflict)
          expect(response.parsed_body["detail"]).to eq("Weather already exists for training session")
        end
      end

      context "with missing weather param" do
        it "does not create a new weather and returns a 400 Bad Request error" do
          expect {
            post api_v1_training_session_weather_path(training_session),
              params: { conditions: {
                temperature: 20,
                temperature_unit: "c",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "with an invalid weather param" do
        it "does not create a new weather and returns a 422 Unprocessable Content error" do
          expect {
            post api_v1_training_session_weather_path(training_session), params: {
              weather: {
                temperature: 20.22,
                temperature_unit: "C",
                humidity: 101,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:unprocessable_content)
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must be less than or equal to 100",
            "pointer" => "#/weather/humidity"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must have at most one decimal place",
            "pointer" => "#/weather/temperature"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Is not included in the list",
            "pointer" => "#/weather/temperature_unit"
          )
        end
      end

      context "with all weather params blank" do
        it "does not update weather and returns a 204 No Content error" do
          expect {
            post api_v1_training_session_weather_path(training_session), params: {
              weather: {
                temperature: nil,
                temperature_unit: nil,
                humidity: nil,
                conditions: ""
              } },
              headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:no_content)
        end
      end

      it "creates a new weather" do
        expect {
          post api_v1_training_session_weather_path(training_session), params: {
            weather: {
              temperature: 20,
              temperature_unit: "c",
              humidity: 50,
              conditions: "sunny"
            } },
            headers: auth_headers
        }.to change(Weather, :count).by(1)
          expect(response).to have_http_status(:created)
          expect(response.parsed_body["weather"]["temperature"]).to eq(20)
          expect(response.parsed_body["weather"]["temperature_unit"]).to eq("c")
          expect(response.parsed_body["weather"]["humidity"]).to eq(50)
          expect(response.parsed_body["weather"]["conditions"]).to eq("sunny")
      end
    end
  end

  # update weather
  describe "PATCH /api/v1/training_sessions/:training_session_id/weather" do
    let!(:weather) { create(:weather, training_session: training_session) }

    context "when not logged in" do
      it "does not update weather and returns a 401 Unauthorized error" do
          expect {
            patch api_v1_training_session_weather_path(training_session), params: {
              weather: {
                temperature: 20,
                temperature_unit: "c",
                humidity: 50,
                conditions: "sunny"
              } }
          }.not_to change { weather.reload.attributes }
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
        it "does not update weather and returns a 404 Not Found error" do
          expect {
            patch api_v1_training_session_weather_path(999999999), params: {
              weather: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change { weather.reload.attributes }
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with a training session that is not owned by the user" do
        let(:other_user) { create(:user, :activated, email: "other@example.com") }
        let(:other_user_training_session) { create(:training_session, :strength_training, user: other_user) }
        it "does not update weather and returns a 404 Not Found error" do
          expect {
            patch api_v1_training_session_weather_path(other_user_training_session), params: {
              weather: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } }, headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with an indoor training session" do
        let(:indoor_training_session) { create(:training_session, :indoor, user: user) }
        it "does not create a new weather and returns a 400 Bad Request error" do
          expect {
            patch api_v1_training_session_weather_path(indoor_training_session), params: {
              weather: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change(Weather, :count)
          expect(response).to have_http_status(:bad_request)
          expect(response.parsed_body["detail"]).to eq("Weather cannot be logged for indoor training sessions")
        end
      end

      context "with missing weather param" do
        it "does not update weather and returns a 400 Bad Request error" do
          expect {
            patch api_v1_training_session_weather_path(training_session), params: {
              conditions: {
                temperature: 20,
                temperature_unit: "C",
                humidity: 50,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change { weather.reload.attributes }
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "with an invalid weather param" do
        it "does not update weather and returns a 422 Unprocessable Content error" do
          expect {
            patch api_v1_training_session_weather_path(training_session), params: {
              weather: {
                temperature: 20.22,
                temperature_unit: "C",
                humidity: 101,
                conditions: "sunny"
              } },
              headers: auth_headers
          }.not_to change { weather.reload.attributes }
          expect(response).to have_http_status(:unprocessable_content)
          expect(response.parsed_body["errors"]).to include(
              "detail" => "Must have at most one decimal place",
              "pointer" => "#/weather/temperature"
            )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Is not included in the list",
            "pointer" => "#/weather/temperature_unit"
          )
        end
      end

      context "with all weather params blank" do
        it "deletes weather and returns a 204 No Content error" do
          expect {
            patch api_v1_training_session_weather_path(training_session), params: {
              weather: {
                temperature: nil,
                temperature_unit: nil,
                humidity: nil,
                conditions: ""
              } },
              headers: auth_headers
          }.to change(Weather, :count).by(-1)
          expect(response).to have_http_status(:no_content)
          expect(Weather.find_by(id: weather.id)).to be_nil
        end
      end

      it "updates weather" do
        expect {
          patch api_v1_training_session_weather_path(training_session), params: {
            weather: {
              temperature: 100,
              temperature_unit: "f",
              humidity: 90,
              conditions: "Rainy"
            } },
            headers: auth_headers
        }.to change { weather.reload.attributes }
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
