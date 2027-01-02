require 'rails_helper'

RSpec.describe "Training Session Shoes", type: :request do
  let(:user) { create(:user, :activated) }
  let(:training_session) { create(:training_session, user: user) }
  let(:running_shoe) { create(:running_shoe, user: user) }

  # create
  describe "POST /api/v1/training_sessions/:training_session_id/shoes" do
    context "when not logged in" do
      it "does not create new training session shoe rows and returns a 401 Unauthorized error" do
        expect {
          post api_v1_training_session_training_session_shoes_path(training_session), params: {
            shoes: [
              {
                running_shoe_id: running_shoe.id,
                distance: 8,
                distance_unit: "mi",
                position: 1
              }
            ]
          }
        }.not_to change(TrainingSessionShoe, :count)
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
        it "does not create new training session shoe rows and returns a 404 Not Found error" do
          expect {
            post api_v1_training_session_training_session_shoes_path(999999999), params: {
              shoes: [
                {
                  running_shoe_id: running_shoe.id,
                  distance: 8,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with a training session that is not owned by the user" do
        let(:other_user) { create(:user, :activated, email: "other@example.com") }
        let(:other_user_training_session) { create(:training_session, user: other_user) }
        it "does not create new training session shoe rows and returns a 404 Not Found error" do
          expect {
            post api_v1_training_session_training_session_shoes_path(other_user_training_session), params: {
              shoes: [
                {
                  running_shoe_id: running_shoe.id,
                  distance: 8,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with missing shoes param" do
        it "does not create new training session shoe rows and returns a 400 Bad Request error" do
          expect {
            post api_v1_training_session_training_session_shoes_path(training_session), params: {
              running_shoes: [
                {
                  running_shoe_id: running_shoe.id,
                  distance: 8,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "with shoes that already exist for the session" do
        it "does not create new training session shoe rows and returns a 409 Conflict error" do
          create(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, distance: 8, distance_unit: "mi", position: 1)
          expect {
            post api_v1_training_session_training_session_shoes_path(training_session), params: {
              shoes: [
                {
                  running_shoe_id: running_shoe.id,
                  distance: 8,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:conflict)
          expect(response.parsed_body["detail"]).to eq("Shoes already exist for this session")
        end
      end

      context "with an empty shoes param" do
        it "does not create new training session shoe rows and returns a 400 Bad Request error" do
          expect {
            post api_v1_training_session_training_session_shoes_path(training_session), params: { shoes: [] }, as: :json, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:bad_request)
          expect(response.parsed_body["detail"]).to eq("At least one shoe is required")
        end
      end

      context "with invalid shoes param" do
        it "does not create new training session shoe rows and returns a 422 Unprocessable Content error" do
          expect {
            post api_v1_training_session_training_session_shoes_path(training_session), params: {
              shoes: [ {
                running_shoe_id: running_shoe.id,
                distance: 20,
                distance_unit: "km",
                position: -1
              } ] }, as: :json, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:unprocessable_content)
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must be greater than or equal to 1",
            "pointer" => "#/shoes/0/position"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Distance unit must match the session",
            "pointer" => "#/shoes_used"
          )
        end
      end

      context "with valid shoes param" do
        it "creates new training session shoe rows and returns a 201 Created status" do
          expect {
            post api_v1_training_session_training_session_shoes_path(training_session), params: {
              shoes: [
                {
                  running_shoe_id: running_shoe.id,
                  distance: 8,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.to change(TrainingSessionShoe, :count).by(1)
          expect(response).to have_http_status(:created)
          expect(response.parsed_body["shoes"].size).to eq(1)
          expect(response.parsed_body["shoes"][0]["running_shoe_id"]).to eq(running_shoe.id)
          expect(response.parsed_body["shoes"][0]["distance"]).to eq(8)
          expect(response.parsed_body["shoes"][0]["distance_unit"]).to eq("mi")
          expect(response.parsed_body["shoes"][0]["position"]).to eq(1)
        end
      end
    end
  end

  # update
  describe "PUT /api/v1/training_sessions/:training_session_id/shoes" do
    context "when not logged in" do
      it "does not update the training session shoe row(s) and returns a 401 Unauthorized error" do
        expect {
          put api_v1_training_session_training_session_shoes_path(training_session), params: {
            shoes: [ {
              running_shoe_id: running_shoe.id,
              distance: 6.2,
              distance_unit: "mi",
              position: 1
            } ]
          }
        }.not_to change(TrainingSessionShoe, :count)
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
        it "does not update any training session shoe rows and returns a 404 Not Found error" do
          expect {
            put api_v1_training_session_training_session_shoes_path(999999999), params: {
              shoes: [
                {
                  running_shoe_id: running_shoe.id,
                  distance: 6.2,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with a training session that is not owned by the user" do
        let(:other_user) { create(:user, :activated, email: "other@example.com") }
        let(:other_user_training_session) { create(:training_session, user: other_user) }
        it "does not update training session shoe rows and returns a 404 Not Found error" do
          expect {
            put api_v1_training_session_training_session_shoes_path(other_user_training_session), params: {
              shoes: [
                {
                  running_shoe_id: running_shoe.id,
                  distance: 6.2,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:not_found)
        end
      end

      context "with missing shoes param" do
        it "does not create new training session shoe rows and returns a 400 Bad Request error" do
          expect {
            put api_v1_training_session_training_session_shoes_path(training_session), params: {
              running_shoes: [
                {
                  running_shoe_id: running_shoe.id,
                  distance: 6.2,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:bad_request)
        end
      end

      context "with invalid shoes param" do
        let!(:training_session_shoe) do
          create(
            :training_session_shoe,
            training_session: training_session,
            running_shoe: running_shoe,
            distance: 8,
            distance_unit: "mi",
            position: 1
          )
        end

        it "does not update the training session shoe row(s) and returns a 422 Unprocessable Content error" do
          expect {
            put api_v1_training_session_training_session_shoes_path(training_session), params: {
              shoes: [ {
                running_shoe_id: running_shoe.id,
                distance: 20,
                distance_unit: "km",
                position: -1
              } ] }, as: :json, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:unprocessable_content)
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Must be greater than or equal to 1",
            "pointer" => "#/shoes/0/position"
          )
          expect(response.parsed_body["errors"]).to include(
            "detail" => "Distance unit must match the session",
            "pointer" => "#/shoes_used"
          )
          expect(training_session.reload.shoes_used.first.distance).to eq(8)
          expect(training_session_shoe.reload).to have_attributes(
            id: training_session_shoe.id,
            running_shoe_id: running_shoe.id,
            distance: 8,
            distance_unit: "mi",
            position: 1
          )
        end
      end

      context "with valid shoes param" do
        let!(:training_session_shoe) do
          create(
            :training_session_shoe,
            training_session: training_session,
            running_shoe: running_shoe,
            distance: 8,
            distance_unit: "mi",
            position: 1
          )
        end
        let!(:new_running_shoe) { create(:running_shoe, user: user) }

        it "updates the training session shoe row(s) and returns a 200 OK status" do
          expect {
            put api_v1_training_session_training_session_shoes_path(training_session), params: {
              shoes: [
                {
                  id: training_session_shoe.id,
                  running_shoe_id: running_shoe.id,
                  distance: 6.2,
                  distance_unit: "mi",
                  position: 1
                }
              ]
            }, headers: auth_headers
          }.not_to change(TrainingSessionShoe, :count)
          expect(response).to have_http_status(:ok)
          expect(response.parsed_body["shoes"].size).to eq(1)
          expect(response.parsed_body["shoes"][0]["running_shoe_id"]).to eq(running_shoe.id)
          expect(response.parsed_body["shoes"][0]["distance"]).to eq(6.2)
          expect(training_session.reload.shoes_used.first.distance).to eq(6.2)
          expect(training_session.reload.shoes_used.first.id).to eq(training_session_shoe.id)
        end

        it "can add new training session shoe rows" do
          expect {
            put api_v1_training_session_training_session_shoes_path(training_session), params: {
              shoes: [
                {
                  id: training_session_shoe.id,
                  running_shoe_id: running_shoe.id,
                  distance: 4,
                  distance_unit: "mi",
                  position: 1
                },
                {
                  running_shoe_id: new_running_shoe.id,
                  distance: 4,
                  distance_unit: "mi",
                  position: 2
                }
              ]
            }, headers: auth_headers
          }.to change(TrainingSessionShoe, :count).by(1)
          expect(response).to have_http_status(:ok)
          expect(response.parsed_body["shoes"].size).to eq(2)

          training_session.reload
          saved_new_shoe = training_session.shoes_used.find_by!(running_shoe_id: new_running_shoe.id)

          expect(training_session.shoes_used.map(&:id)).to contain_exactly(
            training_session_shoe.id,
            saved_new_shoe.id
          )
          expect(response.parsed_body["shoes"].map { |shoe| shoe["id"] }).to contain_exactly(
            training_session_shoe.id,
            saved_new_shoe.id
          )
        end
      end

      context "with an empty shoes param" do
        before do
          create(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, distance: 8, distance_unit: "mi", position: 1)
        end
        it "clears any existing training session shoe row(s) and returns a 200 OK status" do
          expect {
            put api_v1_training_session_training_session_shoes_path(training_session), params: { shoes: [] }, as: :json, headers: auth_headers
          }.to change(TrainingSessionShoe, :count).by(-1)

          expect(response).to have_http_status(:ok)
          expect(response.parsed_body["shoes"].size).to eq(0)
          expect(training_session.reload.shoes_used.size).to eq(0)
        end
      end
    end
  end
end
