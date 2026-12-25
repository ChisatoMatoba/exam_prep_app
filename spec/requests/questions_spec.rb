require 'rails_helper'

RSpec.describe 'Questions', type: :request do
  describe 'DELETE /question_categories/:question_category_id/questions' do
    let(:question_category) { create(:question_category) }
    let!(:question) { create(:question, question_category: question_category) }
    let!(:other_question) { create(:question) }

    before do
      [question, other_question].each do |q|
        create(:choice, question: q)
        create(:memo, question: q)
        create(:quiz_result, question: q, question_category: q.question_category)
      end
    end

    it 'オーナーは問題をすべて削除でき、選択肢・メモ・成績も削除されること' do
      sign_in create(:user, :owner)
      delete question_category_questions_path(question_category)

      expect(response).to redirect_to(category_question_category_path(question_category.category, question_category))
      expect(flash[:notice]).to eq('問題をすべて削除しました。')
      # 問題集そのものと、ほかの問題集のデータは残る
      expect(QuestionCategory.exists?(question_category.id)).to be(true)
      expect(Question.all).to contain_exactly(other_question)
      [Choice, Memo, QuizResult].each { |model| expect(model.pluck(:question_id)).to eq([other_question.id]) }
    end

    it '削除したあと、同じ問題番号のCSVをアップロードできること' do
      sign_in create(:user, :owner)
      delete question_category_questions_path(question_category)
      file = fixture_file_upload('spec/fixtures/files/valid_file.csv', 'text/csv')
      post question_category_csv_imports_path(question_category), params: { file: file }

      expect(flash[:notice]).to eq('正常にインポートできました')
      expect(question_category.questions.pluck(:number)).to contain_exactly(1, 2, 3)
    end

    %i[admin general].each do |role|
      it "#{role}は削除できないこと" do
        sign_in create(:user, role: role)
        expect { delete question_category_questions_path(question_category) }.not_to change(Question, :count)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('この操作にはオーナー権限が必要です。')
      end
    end
  end
end
