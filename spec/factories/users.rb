FactoryBot.define do
  factory :user do
    name { Faker::Name.name }
    sequence(:email) { |n| "test#{n}#{ENV['ALLOWED_EMAIL_DOMAIN'] || '@example.com'}" }
    password { 'password1234' }
    password_confirmation { 'password1234' }
    role { 'general' }
  end
end
