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

      context "with a training session that is not owned by the user" do
        let(:other_user) { create(:user, :activated, email: "other@example.com") }
        let(:other_user_training_session) { create(:training_session, :strength_training, user: other_user) }
        it "does not create new exercises and returns a 404 Not Found error" do
          expect {
            post api_v1_training_session_strength_training_exercises_path(other_user_training_session), params: {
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
            post api_v1_training_session_strength_training_exercises_path(training_session), params: { exercises: [] }, headers: auth_headers, as: :json
          }.not_to change(StrengthTrainingExercise, :count)
          expect(response).to have_http_status(:bad_request)
          expect(response.parsed_body["detail"]).to eq("At least one exercise is required")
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

      context "with valid exercises param" do
        it "creates new exercises and returns a 201 Created success" do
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
                },
                {
                  name: "Squats",
                  sets: 3,
                  reps: 10,
                  weight: 100,
                  weight_unit: "lbs",
                  bodyweight: false,
                  position: 2
                }
              ] }, headers: auth_headers
          }.to change(StrengthTrainingExercise, :count).by(2)
          expect(response).to have_http_status(:created)
          expect(response.parsed_body["exercises"].first["name"]).to eq("Bench Press")
          expect(response.parsed_body["exercises"].first["sets"]).to eq(3)
          expect(response.parsed_body["exercises"].first["reps"]).to eq(10)
          expect(response.parsed_body["exercises"].first["weight"]).to eq(100)
          expect(response.parsed_body["exercises"].first["weight_unit"]).to eq("lbs")
          expect(response.parsed_body["exercises"].first["bodyweight"]).to eq(false)
          expect(response.parsed_body["exercises"].first["position"]).to eq(1)
          expect(response.parsed_body["exercises"].second["name"]).to eq("Squats")
          expect(response.parsed_body["exercises"].second["sets"]).to eq(3)
          expect(response.parsed_body["exercises"].second["reps"]).to eq(10)
          expect(response.parsed_body["exercises"].second["weight"]).to eq(100)
          expect(response.parsed_body["exercises"].second["weight_unit"]).to eq("lbs")
          expect(response.parsed_body["exercises"].second["bodyweight"]).to eq(false)
          expect(response.parsed_body["exercises"].second["position"]).to eq(2)
        end
      end

      context "with exercises already existing for the session" do
        it "does not create new exercises and returns a 409 Conflict error" do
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
              ] }, headers: auth_headers

          expect {
            post api_v1_training_session_strength_training_exercises_path(training_session), params: {
              exercises: [
                {
                  name: "Squats",
                  sets: 3,
                  reps: 10,
                  weight: 100,
                  weight_unit: "lbs",
                  bodyweight: false,
                  position: 2
                }
              ] }, headers: auth_headers
          }.not_to change(StrengthTrainingExercise, :count)
          expect(response).to have_http_status(:conflict)
        end
      end
    end
  end

  describe "PUT /api/v1/training_sessions/:training_session_id/strength_training_exercises" do
    context "when not logged in" do
      it "does not update exercises and returns a 401 Unauthorized error" do
        expect {
          put api_v1_training_session_strength_training_exercises_path(training_session), params: {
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
        it "does not update exercises and returns a 404 Not Found error" do
          expect {
            put api_v1_training_session_strength_training_exercises_path(999999999), params: {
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

      context "with a training session that is not owned by the user" do
        let(:other_user) { create(:user, :activated, email: "other@example.com") }
        let(:other_user_training_session) { create(:training_session, :strength_training, user: other_user) }
        it "does not update exercises and returns a 404 Not Found error" do
          expect {
            put api_v1_training_session_strength_training_exercises_path(other_user_training_session), params: {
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
        it "does not update exercises and returns a 400 Bad Request error" do
          expect {
            put api_v1_training_session_strength_training_exercises_path(non_strength_training_session), params: {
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
        it "does not update exercises and returns a 400 Bad Request error" do
          expect {
            put api_v1_training_session_strength_training_exercises_path(training_session), params: {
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
        it "does not update exercises and returns a 400 Bad Request error" do
          expect {
            put api_v1_training_session_strength_training_exercises_path(training_session), params: { exercises: [] }, headers: auth_headers, as: :json
          }.not_to change(StrengthTrainingExercise, :count)
          expect(response).to have_http_status(:bad_request)
          expect(response.parsed_body["detail"]).to eq("At least one exercise is required")
        end
      end

      context "with invalid exercises param" do
        it "does not update exercises and returns a 422 Unprocessable Content error" do
          expect {
            put api_v1_training_session_strength_training_exercises_path(training_session), params: {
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

      context "with valid exercises param" do
        it "updates exercises and returns a 200 OK success" do
          expect {
            put api_v1_training_session_strength_training_exercises_path(training_session), params: {
              exercises: [
                {
                  name: "Overhead Press",
                  sets: 2,
                  reps: 6,
                  weight: 75,
                  weight_unit: "lbs",
                  bodyweight: false,
                  position: 1
                },
                {
                  name: "Front Squats",
                  sets: 4,
                  reps: 5,
                  weight: 90,
                  weight_unit: "lbs",
                  bodyweight: false,
                  position: 2
                }
              ] }, headers: auth_headers
          }.to change(StrengthTrainingExercise, :count).by(2)
          expect(response).to have_http_status(:ok)
          expect(response.parsed_body["exercises"].first["name"]).to eq("Overhead Press")
          expect(response.parsed_body["exercises"].first["sets"]).to eq(2)
          expect(response.parsed_body["exercises"].first["reps"]).to eq(6)
          expect(response.parsed_body["exercises"].first["weight"]).to eq(75)
          expect(response.parsed_body["exercises"].first["weight_unit"]).to eq("lbs")
          expect(response.parsed_body["exercises"].first["bodyweight"]).to eq(false)
          expect(response.parsed_body["exercises"].first["position"]).to eq(1)
          expect(response.parsed_body["exercises"].second["name"]).to eq("Front Squats")
          expect(response.parsed_body["exercises"].second["sets"]).to eq(4)
          expect(response.parsed_body["exercises"].second["reps"]).to eq(5)
          expect(response.parsed_body["exercises"].second["weight"]).to eq(90)
          expect(response.parsed_body["exercises"].second["weight_unit"]).to eq("lbs")
          expect(response.parsed_body["exercises"].second["bodyweight"]).to eq(false)
          expect(response.parsed_body["exercises"].second["position"]).to eq(2)
        end
      end

      context "with exercises already existing for the session" do
        let!(:exercises) do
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
              },
              {
                name: "Squats",
                sets: 4,
                reps: 5,
                weight: 90,
                weight_unit: "lbs",
                bodyweight: false,
                position: 2
              }
            ] }, headers: auth_headers
          response.parsed_body["exercises"]
        end

        context "with omitted exercises" do
          it "deletes omitted exercises and updates remaining exercises and returns a 200 OK success" do
            expect {
              put api_v1_training_session_strength_training_exercises_path(training_session), params: {
                exercises: [
                  {
                    id: exercises.second["id"],
                    name: "Front Squats",
                    sets: 4,
                    reps: 5,
                    weight: 90,
                    weight_unit: "lbs",
                    bodyweight: false,
                    position: 1
                  },
                  {
                    name: "Overhead Press",
                    sets: 2,
                    reps: 6,
                    weight: 75,
                    weight_unit: "lbs",
                    bodyweight: false,
                    position: 2
                  }
                ] }, headers: auth_headers
              }.not_to change(StrengthTrainingExercise, :count)
              expect(response).to have_http_status(:ok)
              expect(response.parsed_body["exercises"].first["name"]).to eq("Front Squats")
              expect(response.parsed_body["exercises"].first["sets"]).to eq(4)
              expect(response.parsed_body["exercises"].first["reps"]).to eq(5)
              expect(response.parsed_body["exercises"].first["weight"]).to eq(90)
              expect(response.parsed_body["exercises"].first["weight_unit"]).to eq("lbs")
              expect(response.parsed_body["exercises"].first["bodyweight"]).to eq(false)
              expect(response.parsed_body["exercises"].first["position"]).to eq(1)
              expect(response.parsed_body["exercises"].second["name"]).to eq("Overhead Press")
              expect(response.parsed_body["exercises"].second["sets"]).to eq(2)
              expect(response.parsed_body["exercises"].second["reps"]).to eq(6)
              expect(response.parsed_body["exercises"].second["weight"]).to eq(75)
              expect(response.parsed_body["exercises"].second["weight_unit"]).to eq("lbs")
              expect(response.parsed_body["exercises"].second["bodyweight"]).to eq(false)
              expect(response.parsed_body["exercises"].second["position"]).to eq(2)
            end
          end

        context "with valid exercises param" do
          it "updates exercises and returns a 200 OK success" do
            expect {
              put api_v1_training_session_strength_training_exercises_path(training_session), params: {
                exercises: [
                  {
                    name: "Squats",
                    sets: 4,
                    reps: 5,
                    weight: 90,
                    weight_unit: "lbs",
                    bodyweight: false,
                    position: 1
                  }
                ] }, headers: auth_headers
            }.to change(StrengthTrainingExercise, :count).by(-1)
            expect(response).to have_http_status(:ok)
            expect(response.parsed_body["exercises"].first["name"]).to eq("Squats")
            expect(response.parsed_body["exercises"].first["sets"]).to eq(4)
            expect(response.parsed_body["exercises"].first["reps"]).to eq(5)
            expect(response.parsed_body["exercises"].first["weight"]).to eq(90)
            expect(response.parsed_body["exercises"].first["weight_unit"]).to eq("lbs")
            expect(response.parsed_body["exercises"].first["bodyweight"]).to eq(false)
            expect(response.parsed_body["exercises"].first["position"]).to eq(1)
          end
        end
      end
    end
  end
end
