FactoryBot.define do
  factory :training_session_shoe do
    training_session
    running_shoe { association :running_shoe, user: training_session.user }
    sequence(:position) { |n| n }

    trait :with_distance do
      distance { 5.0 }
      distance_unit { "mi" }
    end

    trait :with_distance_in_kilometers do
      distance { 8.0 }
      distance_unit { "km" }
    end
  end
end
