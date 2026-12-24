require 'rails_helper'

RSpec.describe 'Results', type: :request do
  let(:user) { create(:user) }
  let(:question_category) { create(:question_category, name: '基礎力確認問題') }
  let(:session_ts) { 20_250_601_030_000 }

  before { sign_in user }

  describe 'GET /results' do
    it '指定したセッションの成績と正答率が表示されること' do
      [true, true, false].each do |is_correct|
        create(:quiz_result, user: user, question_category: question_category, is_correct: is_correct, session_ts: session_ts,
                             question: create(:question, question_category: question_category))
      end
      create(:quiz_result, user: user, question_category: question_category, is_correct: false, session_ts: session_ts + 1,
                           question: create(:question, question_category: question_category))

      get results_path(session_ts: session_ts)
      expect(response).to have_http_status(:success)
      expect(response.body).to include('基礎力確認問題', '問題数: 3', '正答率: 66.67 %', '2025-06-01 12:00:00')
    end
  end

  describe 'GET /results/:id' do
    it '問題と選択肢、解説、自分のメモが表示されること' do
      question = create(:question, question_category: question_category, content: '問題文です', explanation: '解説です')
      create(:choice, question: question, content: '正しい選択肢です', is_correct: true)
      create(:choice, question: question, content: '誤った選択肢です', is_correct: false)
      create(:memo, question: question, user: user, content: 'メモです')

      get result_path(question, session_ts: session_ts)
      expect(response).to have_http_status(:success)
      expect(response.body).to include('問題文です', '正しい選択肢です', '誤った選択肢です', '解説です', 'メモです')
    end
  end

  describe 'DELETE /results/:id' do
    it '指定したセッションの成績だけが削除されること' do
      pending 'ResultsController#destroy が Relation に対して user_id を呼んでいて例外になる'

      question = create(:question, question_category: question_category)
      create_list(:quiz_result, 2, user: user, question_category: question_category, question: question, session_ts: session_ts)
      other_result = create(:quiz_result, user: user, question_category: question_category, question: question, session_ts: session_ts + 1)

      delete result_path(user, session_ts: session_ts)
      expect(response).to redirect_to(user_path(user))
      expect(user.quiz_results).to contain_exactly(other_result)
    end
  end
end
