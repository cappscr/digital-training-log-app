require 'rails_helper'

RSpec.describe TrainingSession, type: :model do
  describe "valid record" do
    it "is valid with valid attributes" do
      training_session = build(:training_session)
      expect(training_session).to be_valid
    end

    it "can be persisted" do
      training_session = create(:training_session)
      expect(training_session).to be_persisted
      expect(training_session.user).to be_present
      expect(training_session.sport_details).to be_a(RunningTrainingSession)
    end
  end

  describe "associations" do
    it "belongs to a user" do
      association = described_class.reflect_on_association(:user)
      expect(association.macro).to eq(:belongs_to)
    end

    it "belongs to a polymorphic sport details record" do
      association = described_class.reflect_on_association(:sport_details)
      expect(association.macro).to eq(:belongs_to)
      expect(association.options[:polymorphic]).to be true
    end
  end

  describe "delegated types" do
    it "supports the expected sport details types" do
      expect(described_class.sport_details_types).to contain_exactly(
        "RunningTrainingSession",
        "CrossTrainingSession",
        "StrengthTrainingSession",
      )
    end

    it "destroys the sport details record when the training session is destroyed" do
      training_session = create(:training_session)
      sport_details = training_session.sport_details

      expect { training_session.destroy }.to change(RunningTrainingSession, :count).by(-1)
      expect(RunningTrainingSession.exists?(sport_details.id)).to be false
    end
  end

  describe "location_type" do
    it "defines outdoor and indoor values" do
      expect(described_class.location_types.keys).to contain_exactly("outdoor", "indoor")
    end

    it "defaults to outdoor" do
      training_session = build(:training_session)
      expect(training_session.outdoor?).to be true
    end

    it "can be set to indoor" do
      training_session = build(:training_session, :indoor)
      expect(training_session.indoor?).to be true
    end
  end

  describe "validations" do
    let(:other_user) { create(:user, email: "other@example.com") }
    let(:other_user_shoe) { create(:running_shoe, user: other_user) }

    it "validates the duration_seconds" do
      training_session = build(:training_session, duration_seconds: -1)
      expect(training_session).not_to be_valid
      expect(training_session.errors.full_messages).to include("Duration seconds must be greater than 0")
    end

    it "validates the duration_seconds is an integer" do
      training_session = build(:training_session, duration_seconds: 1.5)
      expect(training_session).not_to be_valid
      expect(training_session.errors.full_messages).to include("Duration seconds must be an integer")
    end

    it "validates the session_date" do
      training_session = build(:training_session, session_date: nil)
      expect(training_session).not_to be_valid
      expect(training_session.errors.full_messages).to include("Session date can't be blank")
    end

    it "validates the shoe distances fit the session distance" do
      running_training_session = create(:training_session)
      running_training_session.shoes_used.build(
        running_shoe: create(:running_shoe, user: running_training_session.user),
        distance: 10,
        distance_unit: "mi",
        position: 1
      )
      expect(running_training_session).not_to be_valid
      expect(running_training_session.errors.full_messages).to include("Shoes used distance total cannot be greater than the session distance")
    end

    it "allows a session to have multiple shoes with distances less than or equal to the session distance" do
      running_training_session = create(:training_session)
      running_shoe = create(:running_shoe, user: running_training_session.user)
      nike_running_shoe = create(:running_shoe, brand: "Nike", model: "Vaporfly", user: running_training_session.user)

      running_training_session.shoes_used.build(
        running_shoe: running_shoe,
        distance: 4,
        distance_unit: "mi",
        position: 1
      )
      running_training_session.shoes_used.build(
        running_shoe: nike_running_shoe,
        distance: 4,
        distance_unit: "mi",
        position: 2
      )
      expect(running_training_session).to be_valid
    end

    it "validates that a session with no distance cannot have shoe distances" do
      strength_training_session = create(:training_session, :strength_training)
      strength_training_session.shoes_used.build(
        running_shoe: create(:running_shoe, user: strength_training_session.user),
        distance: 10,
        distance_unit: "mi",
        position: 1
      )
      expect(strength_training_session).not_to be_valid
      expect(strength_training_session.errors.full_messages).to include("Shoes used cannot include a distance when the session has no distance")
    end

    it "allows a duration-only session to have shoes used with no distance" do
      duration_only_session = create(
        :training_session,
        sport_details: build(:cross_training_session, :minimal)
      )
      duration_only_session.shoes_used.build(
        running_shoe: create(:running_shoe, user: duration_only_session.user),
        distance: nil,
        distance_unit: nil,
        position: 1
      )
      expect(duration_only_session).to be_valid
    end

    it "validates that the shoe distances fit the session distance unit" do
      running_training_session = create(:training_session)
      running_training_session.shoes_used.build(
        running_shoe: create(:running_shoe, user: running_training_session.user),
        distance: 10,
        distance_unit: "km",
        position: 1
      )

      expect(running_training_session).not_to be_valid
      expect(running_training_session.errors.full_messages).to include("Shoes used distance unit must match the session")
    end

    it "validates that the shoes belong to the user" do
      training_session = create(:training_session)
      training_session.shoes_used.build(
        running_shoe: other_user_shoe,
        distance: 5,
        distance_unit: "mi",
        position: 1
      )

      expect(training_session.valid?(:sync_shoes)).to be false
      expect(training_session.errors.full_messages).to include("Shoes/0/running shoe must belong to the user")
    end

    it "validates that the shoes were active during the session" do
      training_session = create(:training_session)
      training_session.shoes_used.build(
        running_shoe: create(:running_shoe, user: training_session.user, date_retired: 3.days.ago),
        distance: 5,
        distance_unit: "mi",
        position: 1
      )

      expect(training_session.valid?(:sync_shoes)).to be false
      expect(training_session.errors.full_messages).to include("Session date is after a shoe's retirement date")
      expect(training_session.errors.full_messages).to include("Shoes/0/running shoe must be active on the session date")
    end

    it "validates that the shoes are unique" do
      training_session = create(:training_session)
      running_shoe = create(:running_shoe, user: training_session.user)

      training_session.shoes_used.build(
        running_shoe: running_shoe,
        distance: 3,
        distance_unit: "mi",
        position: 1
      )
      training_session.shoes_used.build(
        running_shoe: running_shoe,
        distance: 3,
        distance_unit: "mi",
        position: 2
      )
      expect(training_session).not_to be_valid
      expect(training_session.errors.full_messages).to include("Shoes/1/running shoe is already on this session")
    end

    it "validates that the shoes are not in the same position" do
      training_session = create(:training_session)
      running_shoe = create(:running_shoe, user: training_session.user)
      nike_running_shoe = create(:running_shoe, brand: "Nike", model: "Vaporfly", user: training_session.user)

      training_session.shoes_used.build(
        running_shoe: running_shoe,
        distance: 4,
        distance_unit: "mi",
        position: 1
      )
      training_session.shoes_used.build(
        running_shoe: nike_running_shoe,
        distance: 4,
        distance_unit: "mi",
        position: 1
      )
      expect(training_session).not_to be_valid
      expect(training_session.errors.full_messages).to include("Shoes must have unique positions")
    end
  end

  describe "duration" do
    it "returns the duration in the expected format" do
      training_session = build(:training_session, duration_seconds: 3600)
      expect(training_session.duration).to eq("1:00:00")
    end

    it "returns the duration in the expected format for durations less than an hour" do
      training_session = build(:training_session, duration_seconds: 60)
      expect(training_session.duration).to eq("1:00")
    end

    it "returns the duration in the expected format for durations less than a minute" do
      training_session = build(:training_session, duration_seconds: 10)
      expect(training_session.duration).to eq("10")
    end
  end
end
