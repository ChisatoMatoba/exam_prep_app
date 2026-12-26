require 'rails_helper'

RSpec.describe 'Quiz', type: :request do
  let(:user) { create(:user) }
  let(:question_category) { create(:question_category) }
  let!(:questions) { create_list(:question, 3, question_category: question_category) }

  before { sign_in user }

  # 現在のクイズの出題順に、問題ページのパスを返す
  def quiz_paths
    session[:question_ids].map { |id| question_category_question_path(question_category, id) }
  end

  # 正解と不正解の選択肢を作成し、どちらか一方を選んで回答する
  def answer(question, correct:)
    choice = create(:choice, question: question, is_correct: true)
    wrong_choice = create(:choice, question: question, is_correct: false)
    post question_category_question_check_answers_path(question_category, question),
         params: { choice_ids: [correct ? choice.id : wrong_choice.id] }, as: :json
  end

  describe 'POST /question_categories/:question_category_id/start_quiz' do
    context '順番に出題する場合' do
      it '問題集の全問題が出題対象になり、最初の問題にリダイレクトされること' do
        post question_category_start_quiz_path(question_category, random: false)
        expect(session[:question_ids]).to match_array(questions.map(&:id))
        expect(response).to redirect_to(quiz_paths.first)
      end
    end

    context 'ランダムに出題する場合' do
      it '並び替えた順番の最初の問題にリダイレクトされること' do
        shuffled_ids = questions.map(&:id).rotate(1)
        allow_any_instance_of(QuestionCategory).to receive(:prepare_quiz).with(true).and_return(shuffled_ids)

        post question_category_start_quiz_path(question_category, random: true)
        expect(session[:question_ids]).to eq(shuffled_ids)
        expect(response).to redirect_to(question_category_question_path(question_category, shuffled_ids.first))
      end
    end

    context '問題集に問題がない場合' do
      it '問題一覧に戻り、メッセージが表示されること' do
        post question_category_start_quiz_path(create(:question_category), random: false)
        expect(response).to redirect_to(categories_path)
        expect(flash[:alert]).to eq('この問題集にはまだ問題がありません。')
      end
    end

    context '前回の回答が残っている場合' do
      it '回答がリセットされること' do
        post question_category_start_quiz_path(question_category, random: false)
        answer(questions.first, correct: true)
        expect(session[:results]).to be_present

        post question_category_start_quiz_path(question_category, random: false)
        expect(session[:results]).to be_nil
      end
    end
  end

  describe 'POST /results/:id/retry_quiz' do
    let(:session_ts) { 20_250_601_030_000 }

    def create_result(question, is_correct:, user: self.user)
      create(:quiz_result, user: user, question: question, question_category: question_category, is_correct: is_correct, session_ts: session_ts)
    end

    it '間違えた問題だけが出題され、やり直した結果が新しい成績として登録されること' do
      create_result(questions.first, is_correct: true)
      create_result(questions.second, is_correct: false)
      create_result(questions.third, is_correct: false)

      post retry_quiz_result_path(session_ts)
      expect(session[:question_ids]).to eq([questions.second.id, questions.third.id])
      expect(response).to redirect_to(quiz_paths.first)
      follow_redirect!
      expect(response.body).to include('(1 / 2)')

      answer(questions.second, correct: true)
      get next_question_category_question_path(question_category, questions.second)
      expect(response).to redirect_to(quiz_paths.second)
      answer(questions.third, correct: false)
      get next_question_category_question_path(question_category, questions.third)

      expect { follow_redirect! }.to change(user.quiz_results, :count).by(2)
      # 元の成績は変わらない
      expect(user.quiz_results.incorrect_question_ids(session_ts)).to eq([questions.second.id, questions.third.id])
    end

    it '前回の回答がリセットされること' do
      create_result(questions.first, is_correct: false)
      post question_category_start_quiz_path(question_category, random: false)
      answer(questions.second, correct: true)

      post retry_quiz_result_path(session_ts)
      expect(session[:results]).to be_nil
    end

    context '間違えた問題がない場合' do
      it 'マイページに戻り、メッセージが表示されること' do
        create_result(questions.first, is_correct: true)

        post retry_quiz_result_path(session_ts)
        expect(response).to redirect_to(user_path(user))
        expect(flash[:alert]).to eq('やり直す問題が見つかりませんでした。')
      end
    end

    context '他のユーザーの成績の場合' do
      it 'オーナーでも、やり直せないこと' do
        create_result(questions.first, is_correct: false, user: create(:user))
        sign_in create(:user, :owner)

        post retry_quiz_result_path(session_ts)
        expect(session[:question_ids]).to be_nil
        expect(flash[:alert]).to eq('やり直す問題が見つかりませんでした。')
      end
    end
  end

  describe 'GET /question_categories/:question_category_id/questions/:id' do
    it '問題文と選択肢、何問目かが表示されること' do
      post question_category_start_quiz_path(question_category, random: false)
      question = Question.find(session[:question_ids].second)
      choice = create(:choice, question: question, content: '選択肢の内容')

      get quiz_paths.second
      expect(response).to have_http_status(:success)
      expect(response.body).to include(question.content, choice.content, '(2 / 3)')
    end
  end

  describe 'GET /question_categories/:question_category_id/questions/:id/next' do
    before { post question_category_start_quiz_path(question_category, random: false) }

    context '次の問題がある場合' do
      it '次の問題にリダイレクトされること' do
        get next_question_category_question_path(question_category, session[:question_ids].first)
        expect(response).to redirect_to(quiz_paths.second)
      end
    end

    context '最後の問題の場合' do
      it 'クイズ結果の登録にリダイレクトされること' do
        get next_question_category_question_path(question_category, session[:question_ids].last)
        expect(response).to redirect_to(create_quiz_results_path)
      end
    end
  end

  describe 'GET /results/create_quiz' do
    before { post question_category_start_quiz_path(question_category, random: false) }

    it '回答した内容がクイズ結果として登録され、結果ページにリダイレクトされること' do
      answer(questions.first, correct: true)
      answer(questions.second, correct: false)

      expect { get create_quiz_results_path }.to change(user.quiz_results, :count).by(2)

      correct_result = user.quiz_results.find_by!(question: questions.first)
      wrong_result = user.quiz_results.find_by!(question: questions.second)
      expect(correct_result).to have_attributes(is_correct: true, question_category: question_category)
      expect(correct_result.selected).to eq(correct_result.correct)
      expect(wrong_result.is_correct).to be false
      expect(wrong_result.selected).not_to eq(wrong_result.correct)
      expect(wrong_result.session_ts).to eq(correct_result.session_ts)
      expect(response).to redirect_to(results_path(session_ts: correct_result.session_ts))
    end
  end
end
