class QuestionCategory < ApplicationRecord
  belongs_to :category
  has_many :questions, -> { order(:number) }, dependent: :destroy, inverse_of: :question_category
  has_many :quiz_results, dependent: :destroy

  validates :name, presence: true

  def prepare_quiz(randomize)
    question_ids = questions.pluck(:id)
    question_ids.shuffle! if randomize
    question_ids
  end
end
