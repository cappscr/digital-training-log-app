require 'rails_helper'

RSpec.describe TrainingSessionShoe, type: :model do
  let(:user) { create(:user) }
  let(:training_session) { create(:training_session, user: user) }
  let(:running_shoe) { create(:running_shoe, user: user) }

  describe "validations" do
    it "validates distance unit is present if distance is present" do
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, distance: 10.0)
      expect(training_session_shoe).not_to be_valid
    end

    it "validates distance unit is either 'km' or 'mi'" do
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, distance: 10.0, distance_unit: "m")
      expect(training_session_shoe).not_to be_valid
    end

    it "validates distance is greater than 0 if distance is present" do
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, distance: 0.0, distance_unit: "mi")
      expect(training_session_shoe).not_to be_valid
    end

    it "validates position is present" do
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, position: nil)
      expect(training_session_shoe).not_to be_valid
    end

    it "validates position is an integer" do
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, position: 1.5)
      expect(training_session_shoe).not_to be_valid
    end

    it "validates position is greater than or equal to 1" do
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, position: 0)
      expect(training_session_shoe).not_to be_valid
    end

    it "validates position is unique within the training session" do
      create(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, position: 1)
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: build(:running_shoe, user: user), position: 1)
      expect(training_session_shoe).not_to be_valid
    end

    it "validates running shoe is unique within the training session" do
      create(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, position: 1)
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, position: 2)
      expect(training_session_shoe).not_to be_valid
    end

    it "is valid with both distance and distance unit blank" do
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, distance: nil, distance_unit: nil)
      expect(training_session_shoe).to be_valid
    end

    it "is valid with both distance and distance unit present" do
      training_session_shoe = build(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, distance: 10.0, distance_unit: "km")
      expect(training_session_shoe).to be_valid
    end

    it "is valid when the same shoe and same position are on different training sessions" do
      create(:training_session_shoe, training_session: training_session, running_shoe: running_shoe, position: 1)
      training_session_shoe = build(:training_session_shoe, training_session: create(:training_session, user: user), running_shoe: running_shoe, position: 1)
      expect(training_session_shoe).to be_valid
    end
  end
end
