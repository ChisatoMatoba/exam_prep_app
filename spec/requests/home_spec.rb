require 'rails_helper'

RSpec.describe 'Home', type: :request do
  describe 'GET /' do
    context 'ログインしていない場合' do
      it 'ログインとユーザー登録のリンクが表示されること' do
        get root_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include('問題集アプリ', new_user_session_path, new_user_registration_path)
      end
    end

    context 'ログインしている場合' do
      let(:user) { create(:user) }

      it 'マイページのリンクが表示され、ユーザー登録のリンクは表示されないこと' do
        sign_in user
        get root_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include(user_path(user))
        expect(response.body).not_to include(new_user_registration_path)
      end
    end
  end

  describe 'GET /csv_upload_guidelines' do
    it 'CSVアップロードガイドラインが表示されること' do
      get csv_upload_guidelines_path
      expect(response).to have_http_status(:success)
      expect(response.body).to include('CSVアップロードガイドライン')
    end

    it '掲載しているCSVの例が、そのまま登録できること' do
      get csv_upload_guidelines_path
      question_category = create(:question_category)
      Tempfile.create(['sample', '.csv']) do |file|
        file.write(Capybara.string(response.body).find('#sample_csv').text)
        file.flush
        Question.import(file, question_category, false)
      end

      questions = question_category.questions.order(:number)
      expect(questions.map(&:number)).to eq([1, 2])
      expect(questions.first.choices.where(is_correct: true).pluck(:content)).to contain_exactly('2', '4')
      expect(questions.second.content).to include('puts "hello".upcase')
    end
  end
end
