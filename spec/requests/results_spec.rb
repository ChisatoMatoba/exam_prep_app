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
      expect(Capybara.string(response.body)).to have_link('←問題一覧に戻る', href: categories_path)
    end

    describe '間違えた問題をやり直すボタン' do
      def create_results(user, *answers)
        answers.each do |is_correct|
          create(:quiz_result, user: user, question_category: question_category, is_correct: is_correct, session_ts: session_ts,
                               question: create(:question, question_category: question_category))
        end
      end

      it '間違えた問題があるとき、問題数つきで表示されること' do
        create_results(user, true, false, false)

        get results_path(session_ts: session_ts)
        page = Capybara.string(response.body)
        expect(page).to have_button('間違えた問題だけやり直す（2問）')
        expect(page).to have_css("form[action='#{retry_quiz_result_path(session_ts)}'][method='post']")
      end

      it '全問正解のときは表示されないこと' do
        create_results(user, true, true)

        get results_path(session_ts: session_ts)
        expect(Capybara.string(response.body)).to have_no_button('間違えた問題だけやり直す')
      end

      it 'オーナーが他のユーザーの成績を見るときは表示されないこと' do
        other_user = create(:user)
        create_results(other_user, false)
        sign_in create(:user, :owner)

        get results_path(session_ts: session_ts, user_id: other_user.id)
        expect(response).to have_http_status(:success)
        expect(Capybara.string(response.body)).to have_no_button('間違えた問題だけやり直す')
      end
    end

    context '他のユーザーの成績の場合' do
      let(:other_user) { create(:user) }

      before do
        create(:quiz_result, user: other_user, question_category: question_category, session_ts: session_ts,
                             question: create(:question, question_category: question_category))
      end

      it '一般ユーザーは表示できず、マイページにリダイレクトされること' do
        [{ session_ts: session_ts }, { session_ts: session_ts, user_id: other_user.id }].each do |params|
          get results_path(params)
          expect(response).to redirect_to(user_path(user))
          expect(flash[:alert]).to eq('成績が見つかりませんでした。')
        end
      end

      it '同じ日時に自分の成績があるとき、自分の成績だけが表示されること' do
        create(:quiz_result, user: user, question_category: question_category, session_ts: session_ts,
                             question: create(:question, question_category: question_category))

        get results_path(session_ts: session_ts)
        expect(response.body).to include('問題数: 1')
      end

      it 'オーナーは、対象のユーザーのマイページから表示できること' do
        sign_in create(:user, :owner)
        get user_path(other_user)
        get Capybara.string(response.body).find_link('基礎力確認問題')[:href]
        expect(response).to have_http_status(:success)
        expect(response.body).to include('問題数: 1')

        # 問題ページを開いて結果ページに戻っても、同じユーザーの成績が表示されること
        get Capybara.string(response.body).find_link('問題と解説を見る')[:href]
        get Capybara.string(response.body).find_link('←結果ページに戻る')[:href]
        expect(response).to have_http_status(:success)
        expect(response.body).to include('問題数: 1')
      end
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
    let(:other_user) { create(:user) }
    let(:question) { create(:question, question_category: question_category) }

    def create_result(user, session_ts)
      create(:quiz_result, user: user, question_category: question_category, question: question, session_ts: session_ts)
    end

    context '自分の成績の場合' do
      it 'マイページの削除リンクから、そのセッションの成績だけが削除されること' do
        2.times { create_result(user, session_ts) }
        get user_path(user)
        delete_path = Capybara.string(response.body).find('table.table-striped').find_link('削除')[:href]
        other_session_result = create_result(user, session_ts + 1)
        other_user_result = create_result(other_user, session_ts)

        delete delete_path
        expect(response).to redirect_to(user_path(user))
        expect(flash[:notice]).to eq('クイズ結果が正常に削除されました。')
        expect(QuizResult.all).to contain_exactly(other_session_result, other_user_result)
      end
    end

    context '他のユーザーの成績の場合' do
      before { create_result(other_user, session_ts) }

      it '一般ユーザーは削除できないこと' do
        expect { delete result_path(session_ts, user_id: other_user.id) }.not_to change(QuizResult, :count)
        expect(response).to redirect_to(user_path(user))
        expect(flash[:alert]).to eq('削除するデータが見つかりませんでした。')
      end

      it 'オーナーは、対象のユーザーの成績だけを削除でき、そのユーザーのマイページに戻ること' do
        owner = create(:user, :owner)
        owner_result = create_result(owner, session_ts)

        sign_in owner
        delete result_path(session_ts, user_id: other_user.id)
        expect(response).to redirect_to(user_path(other_user))
        expect(QuizResult.all).to contain_exactly(owner_result)
      end
    end
  end
end
