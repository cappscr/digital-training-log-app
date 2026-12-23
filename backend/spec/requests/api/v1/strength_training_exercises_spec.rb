require 'rails_helper'

RSpec.describe "Strength Training Exercises", type: :request do
  let(:user) { create(:user, :activated) }
  let(:training_session) { create(:training_session, :strength_training, user: user) }
  let(:non_strength_training_session) { create(:training_session, :cross_training, user: user) }

  describe "POST /api/v1/training_sessions/:training_session_id/strength_training_exercises" do
    context "when not logged in" do
      it "does not create new exercises and returns a 401 Unauthorized error" do
        expect {
          post api_v1_training_session_strength_training_exercises_path(training_session), params: {
          exercises: [
            {
              name: "Bench Press",
              sets: 3,
              reps: 10,
              weight: 100,
              weight_unit: "lbs",
              bodyweight: false,
              position: 1
            }
          ] }
        }.not_to change(StrengthTrainingExercise, :count)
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
        it "does not create new exercises and returns a 404 Not Found error" do
          expect {
            post api_v1_training_session_strength_training_exercises_path(999999999), params: {
              exercises: [
                {
                  name: "Bench Press",
                  sets: 3,
                  reps: 10,
                  weight: 100,
                  weight_unit: "lbs",
                  bodyweight: false,
                  position: 1
                }
              ] }, headers: auth_headers
          }.not_to change(StrengthTrainingExercise, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with a non-strength training session" do
        it "does not create new exercises and returns a 400 Bad Request error" do
          expect {
            post api_v1_training_session_strength_training_exercises_path(non_strength_training_session), params: {
              exercises: [
                {
                  name: "Bench Press",
                  sets: 3,
                  reps: 10,
                  weight: 100,
                  weight_unit: "lbs",
                  bodyweight: false,
                  position: 1
                }
              ] }, headers: auth_headers
          }.not_to change(StrengthTrainingExercise, :count)
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "with missing exercises param" do
        it "does not create new exercises and returns a 400 Bad Request error" do
          expect {
            post api_v1_training_session_strength_training_exercises_path(training_session), params: {
              strength_exercises: [
                {
                  name: "Bench Press",
                  sets: 3,
                  reps: 10,
                  weight: 100,
                  weight_unit: "lbs",
                  bodyweight: false,
                  position: 1
                }
              ] }, headers: auth_headers
          }.not_to change(StrengthTrainingExercise, :count)
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "with empty exercises param" do
        it "does not create new exercises and returns a 400 Bad Request error" do
          expect {
            post api_v1_training_session_strength_training_exercises_path(training_session), params: { exercises: [] }, headers: auth_headers
          }.not_to change(StrengthTrainingExercise, :count)
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "with invalid exercises param" do
        it "does not create new exercises and returns a 422 Unprocessable Content error" do
          expect {
            post api_v1_training_session_strength_training_exercises_path(training_session), params: {
              exercises: [
                {
                  name: "",
                  sets: -1,
                  reps: -1,
                  position: -1
                }
              ] }, headers: auth_headers
          }.not_to change(StrengthTrainingExercise, :count)
          expect(response).to have_http_status(:unprocessable_content)
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Can't be blank",
            "pointer" => "#/exercises/0/name"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must be greater than 0",
            "pointer" => "#/exercises/0/sets"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must be greater than 0",
            "pointer" => "#/exercises/0/reps"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Either weight or bodyweight must be present",
            "pointer" => "#/exercises/0"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must be greater than 0",
            "pointer" => "#/exercises/0/position"
          )
        end
      end
    end
  end
end
