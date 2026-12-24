FactoryBot.define do
  factory :question do
    question_category
    sequence(:number)
    content { Faker::Lorem.sentence }
    explanation { Faker::Lorem.sentence }
  end
end
