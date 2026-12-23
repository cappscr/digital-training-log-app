FactoryBot.define do
  factory :strength_training_session do
    trait :with_average_heart_rate do
      average_heart_rate { 130 }
    end
  end
end
