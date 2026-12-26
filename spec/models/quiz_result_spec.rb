require 'rails_helper'

RSpec.describe QuizResult, type: :model do
  describe 'self.aggregate_results_by_session' do
    let(:user) { create(:user) }
    let(:question_category) { create(:question_category) }
    let(:question1) { create(:question, question_category: question_category) }
    let(:question2) { create(:question, question_category: question_category) }
    let(:question3) { create(:question, question_category: question_category) }
    let(:other_question_category) { create(:question_category) }
    let(:other_question) { create(:question, question_category: other_question_category) }
    let(:session_ts1) { session_ts2 - 3600 }
    let(:session_ts2) { Time.current.to_i }

    before do
      # session_ts1のセッション
      create(:quiz_result, user: user, question_category: question_category, question: question1, is_correct: true, session_ts: session_ts1)
      create(:quiz_result, user: user, question_category: question_category, question: question2, is_correct: false, session_ts: session_ts1)
      create(:quiz_result, user: user, question_category: question_category, question: question3, is_correct: true, session_ts: session_ts1)

      # session_ts1の他の問題集のセッション
      create(:quiz_result, user: user, question_category: other_question_category, question: other_question, is_correct: false, session_ts: session_ts1)

      # session_ts2のセッション
      create(:quiz_result, user: user, question_category: question_category, question: question1, is_correct: true, session_ts: session_ts2)
      create(:quiz_result, user: user, question_category: question_category, question: question2, is_correct: false, session_ts: session_ts2)
      create(:quiz_result, user: user, question_category: question_category, question: question3, is_correct: false, session_ts: session_ts2)
    end

    it '結果を集計できること' do
      subject = QuizResult.aggregate_results_by_session(user.id)

      expect(subject.to_a.size).to eq(3)
      expect(subject.first.session_ts).to eq(session_ts2)
      expect(subject.first.question_category_id).to eq(question_category.id)
      expect(subject.first.total_questions).to eq(3)
      expect(subject.first.correct_answers).to eq(1)
    end

    it 'セッションタイムスタンプの降順で並んでいること' do
      subject = QuizResult.aggregate_results_by_session(user.id)

      expect(subject.first.session_ts).to eq(session_ts2)
      expect(subject.second.session_ts).to eq(session_ts1)
    end

    it '同じセッションタイムスタンプでも問題集が異なる場合は別のセッションとして扱われること' do
      subject = QuizResult.aggregate_results_by_session(user.id)

      expect(subject.to_a.size).to eq(3)
    end

    it '他のユーザーのデータは含まれないこと' do
      other_user = create(:user)
      create(:quiz_result, user: other_user, question_category: question_category, question: question1, is_correct: true, session_ts: session_ts2)

      subject = QuizResult.aggregate_results_by_session(user.id)

      expect(subject.to_a.size).to eq(3)
    end
  end

  describe 'self.incorrect_question_ids' do
    let(:user) { create(:user) }
    let(:questions) { create_list(:question, 3) }
    let(:session_ts) { 20_250_601_030_000 }

    def create_result(question, is_correct:, session_ts: self.session_ts)
      create(:quiz_result, user: user, question: question, question_category: question.question_category, is_correct: is_correct, session_ts: session_ts)
    end

    it '指定したセッションで間違えた問題だけを、解いた順に返すこと' do
      create_result(questions.third, is_correct: false)
      create_result(questions.second, is_correct: true)
      create_result(questions.first, is_correct: false)
      create_result(questions.second, is_correct: false, session_ts: session_ts + 1)

      expect(user.quiz_results.incorrect_question_ids(session_ts)).to eq([questions.third.id, questions.first.id])
    end

    it '同じ問題が重複して登録されていても、1回だけ返すこと' do
      2.times { create_result(questions.first, is_correct: false) }

      expect(user.quiz_results.incorrect_question_ids(session_ts)).to eq([questions.first.id])
    end
  end
end
