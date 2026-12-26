class QuizResult < ApplicationRecord
  belongs_to :user
  belongs_to :question_category
  belongs_to :question

  class << self
    # セッションタイムスタンプで結果を集計する
    def aggregate_results_by_session(user_id)
      where(user_id: user_id)
        .select('session_ts, question_category_id, COUNT(id) as total_questions, SUM(is_correct) as correct_answers')
        .group(:session_ts, :question_category_id)
        .order(session_ts: :desc)
    end

    # 指定したセッションで間違えた問題のIDを、解いた順に返す
    # 同じ問題が重複していると、次の問題に進めなくなるため取り除く
    def incorrect_question_ids(session_ts)
      where(session_ts: session_ts, is_correct: false).order(:id).pluck(:question_id).uniq
    end
  end
end
