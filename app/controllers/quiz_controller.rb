class QuizController < ApplicationController
  before_action :authenticate_user!

  # 問題番号順かランダムでクイズを作成する
  def create
    @question_category = QuestionCategory.find(params[:question_category_id])
    return redirect_to categories_path, alert: 'この問題集にはまだ問題がありません。' if @question_category.questions.empty?

    # セッションのリセット
    reset_session_for_quiz
    # 問題番号順か、ランダムに並び替える
    session[:question_ids] = @question_category.prepare_quiz(params[:random] == 'true')
    # 最初の問題へリダイレクト
    redirect_to question_category_question_path(@question_category, session[:question_ids].first)
  end

  # 自分の過去の成績から、そのときに間違えた問題だけでクイズを作成する
  # params[:id] はセッションタイムスタンプ
  def retry_incorrect
    question_ids = current_user.quiz_results.incorrect_question_ids(params[:id])
    return redirect_to user_path(current_user), alert: 'やり直す問題が見つかりませんでした。' if question_ids.empty?

    reset_session_for_quiz
    session[:question_ids] = question_ids
    first_question = Question.find(question_ids.first)
    redirect_to question_category_question_path(first_question.question_category_id, first_question)
  end

  private

  def reset_session_for_quiz
    session[:question_ids] = nil
    session[:results] = nil
  end
end
