require 'rails_helper'

RSpec.describe 'QuestionCategories', type: :request do
  let(:general_user) { create(:user) }
  let(:admin_user) { create(:user, :admin) }
  let(:owner_user) { create(:user, :owner) }
  let(:category) { create(:category) }

  describe 'GET /new' do
    context 'ユーザーがオーナーの場合' do
      it '問題集作成ページが表示されること' do
        sign_in owner_user
        get new_category_question_category_path(category)
        expect(response).to have_http_status(:success)
      end
    end

    context 'ユーザーが管理者の場合' do
      it '問題集作成ページが表示されること' do
        sign_in admin_user
        get new_category_question_category_path(category)
        expect(response).to have_http_status(:success)
      end
    end

    context 'ユーザーが一般の場合' do
      it 'ルートパスにリダイレクトされること' do
        sign_in general_user
        get new_category_question_category_path(category)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('権限がありません。')
      end
    end
  end

  describe 'POST /create' do
    context 'ユーザーがオーナーの場合' do
      it '新しい問題集が作成されること' do
        sign_in owner_user
        expect do
          post category_question_categories_path(category), params: { question_category: { name: 'New QuestionCategory' } }
        end.to change(QuestionCategory, :count).by(1)
        expect(response).to redirect_to(category_question_category_path(category, QuestionCategory.last))
        expect(flash[:notice]).to eq('問題集が正常に作成されました。')
      end

      it '問題集名が空のとき、作成されず問題集作成ページが表示されること' do
        sign_in owner_user
        expect do
          post category_question_categories_path(category), params: { question_category: { name: '' } }
        end.not_to change(QuestionCategory, :count)
        expect(response).to have_http_status(:unprocessable_entity)
        expect(response.body).to include('問題集作成')
      end
    end

    context 'ユーザーが管理者の場合' do
      it '新しい問題集が作成されること' do
        sign_in admin_user
        expect do
          post category_question_categories_path(category), params: { question_category: { name: 'New QuestionCategory' } }
        end.to change(QuestionCategory, :count).by(1)
        expect(response).to redirect_to(category_question_category_path(category, QuestionCategory.last))
        expect(flash[:notice]).to eq('問題集が正常に作成されました。')
      end
    end

    context 'ユーザーが一般の場合' do
      it '新しい問題集が作成されないこと' do
        sign_in general_user
        expect do
          post category_question_categories_path(category), params: { question_category: { name: 'New QuestionCategory' } }
        end.not_to change(QuestionCategory, :count)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('権限がありません。')
      end
    end
  end

  describe 'GET /show' do
    let(:question_category) { create(:question_category, category: category) }

    context 'ユーザーがオーナーの場合' do
      it '問題集詳細ページが表示されること' do
        sign_in owner_user
        get category_question_category_path(category, question_category)
        expect(response).to have_http_status(:success)
      end
    end

    context 'ユーザーが管理者の場合' do
      it '問題集詳細ページが表示されること' do
        sign_in admin_user
        get category_question_category_path(category, question_category)
        expect(response).to have_http_status(:success)
      end
    end

    context 'ユーザーが一般の場合' do
      it '問題集詳細ページが表示されること' do
        sign_in general_user
        get category_question_category_path(category, question_category)
        expect(response).to have_http_status(:success)
      end
    end
  end

  describe 'GET /show の編集用の表示' do
    let(:question_category) { create(:question_category, category: category) }

    def show_page_as(user)
      sign_in user
      get category_question_category_path(category, question_category)
      response.body
    end

    context '問題がある場合' do
      before { create(:question, question_category: question_category) }

      it 'オーナーには、タイトル編集と全削除が表示されること' do
        expect(show_page_as(owner_user)).to include('タイトルを編集', '問題を全て削除')
      end

      it '管理者には、タイトル編集だけが表示されること' do
        body = show_page_as(admin_user)
        expect(body).to include('タイトルを編集')
        expect(body).not_to include('問題を全て削除')
      end

      it '一般ユーザーには、どちらも表示されないこと' do
        body = show_page_as(general_user)
        expect(body).not_to include('タイトルを編集')
        expect(body).not_to include('問題を全て削除')
      end
    end

    it '問題がない場合、オーナーにも全削除が表示されないこと' do
      expect(show_page_as(owner_user)).not_to include('問題を全て削除')
    end
  end

  describe 'PATCH /update' do
    let(:question_category) { create(:question_category, category: category, name: '変更前') }

    def update_name(name)
      patch category_question_category_path(category, question_category), params: { question_category: { name: name } }
    end

    %i[admin owner].each do |role|
      it "#{role}はタイトルを変更できること" do
        sign_in create(:user, role)
        update_name('変更後')
        expect(question_category.reload.name).to eq('変更後')
        expect(response).to redirect_to(category_question_category_path(category, question_category))
        expect(flash[:notice]).to eq('タイトルを変更しました。')
      end
    end

    it '空のタイトルには変更できないこと' do
      sign_in owner_user
      update_name(' ')
      expect(question_category.reload.name).to eq('変更前')
      expect(response).to redirect_to(category_question_category_path(category, question_category))
      expect(flash[:alert]).to eq('問題集名 が入力されていません')
    end

    it '一般ユーザーは変更できないこと' do
      sign_in general_user
      update_name('変更後')
      expect(question_category.reload.name).to eq('変更前')
      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq('権限がありません。')
    end
  end

  describe 'DELETE /destroy' do
    let!(:question_category) { create(:question_category) }

    context 'ユーザーがオーナーの場合' do
      it '問題集が削除されること' do
        sign_in owner_user
        expect do
          delete category_question_category_path(category, question_category)
        end.to change(QuestionCategory, :count).by(-1)
        expect(response).to redirect_to(categories_path)
        expect(flash[:notice]).to eq('問題集が正常に削除されました。')
      end
    end

    context 'ユーザーが管理者の場合' do
      it '問題集が削除されないこと' do
        sign_in admin_user
        expect do
          delete category_question_category_path(category, question_category)
        end.not_to change(QuestionCategory, :count)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('権限がありません。')
      end
    end

    context 'ユーザーが一般の場合' do
      it '問題集が削除されないこと' do
        sign_in general_user
        expect do
          delete category_question_category_path(category, question_category)
        end.not_to change(QuestionCategory, :count)
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq('権限がありません。')
      end
    end
  end
end
