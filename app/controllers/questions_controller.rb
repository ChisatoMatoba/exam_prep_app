class QuestionsController < ApplicationController
  before_action :authenticate_user!
  before_action :require_owner, only: :destroy_all

  def show
    @question = Question.find(params[:id])
    @choices = @question.choices

    # 現在の問題が全体の中で何問目かを計算
    question_ids = session[:question_ids]
    @current_question_number = question_ids.index(@question.id) + 1
    @total_questions = question_ids.count
  end

  def next
    @question = Question.find(params[:id])
    question_ids = session[:question_ids]

    current_index = question_ids.index(@question.id)
    next_question_id = question_ids[current_index + 1] if current_index

    if next_question_id
      redirect_to question_category_question_path(@question.question_category, next_question_id)
    else
      redirect_to create_quiz_results_path
    end
  end

  # 問題集は残したまま、問題をすべて削除する（選択肢・成績・メモも削除される）
  def destroy_all
    question_category = QuestionCategory.find(params[:question_category_id])
    question_category.questions.destroy_all
    redirect_to category_question_category_path(question_category.category, question_category), notice: '問題をすべて削除しました。'
  end
end
