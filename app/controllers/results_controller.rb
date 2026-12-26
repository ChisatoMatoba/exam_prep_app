class ResultsController < ApplicationController
  before_action :authenticate_user!

  def create_quiz_results
    session_ts = Time.current.strftime('%Y%m%d%H%M%S').to_i
    @quiz_results = save_quiz_results(session[:results], session_ts)

    redirect_to results_path(session_ts: @quiz_results.first.session_ts)
  end

  def index
    @session_ts = params[:session_ts].to_i
    @quiz_results = target_user.quiz_results.where(session_ts: @session_ts).order(:id)
    return redirect_to user_path(target_user), alert: '成績が見つかりませんでした。' if @quiz_results.empty?

    @question_category = QuestionCategory.includes(:category, :questions).find(@quiz_results.first.question_category_id)
    @questions = @question_category.questions

    # 正答率
    correct_answers_count = @quiz_results.where(is_correct: true).count
    total_questions_count = @quiz_results.count
    @accuracy_rate = (correct_answers_count.to_f / total_questions_count * 100).round(2)

    # やり直せるのは自分の成績だけ
    @retry_count = target_user == current_user ? @quiz_results.incorrect_question_ids(@session_ts).size : 0
  end

  def show
    @session_ts = params[:session_ts].to_i
    @question = Question.find(params[:id])
    @choices = @question.choices
  end

  # params[:id] はセッションタイムスタンプ
  def destroy
    if target_user.quiz_results.where(session_ts: params[:id]).destroy_all.any?
      redirect_to user_path(target_user), notice: 'クイズ結果が正常に削除されました。'
    else
      redirect_to user_path(target_user), alert: '削除するデータが見つかりませんでした。'
    end
  end

  private

  def save_quiz_results(results, session_ts)
    quiz_results = []
    results.each do |question_id, result|
      quiz_result = QuizResult.create!(
        user_id: current_user.id,
        question_category_id: QuestionCategory.find(Question.find(question_id).question_category_id).id,
        question_id: question_id,
        selected: result[:selected],
        correct: result[:correct],
        is_correct: result[:is_correct],
        session_ts: session_ts
      )
      quiz_results << quiz_result
    end
    quiz_results
  end

  # 成績を表示・削除する対象のユーザー
  # 他のユーザーを指定できるのはOwnerのみで、Owner以外は常に自分が対象になる
  def target_user
    @target_user ||= current_user.owner? && params[:user_id].present? ? User.find(params[:user_id]) : current_user
  end
end
