require 'rails_helper'

RSpec.describe 'Users', type: :request do
  let(:general_user) { create(:user) }
  let(:admin_user) { create(:user, :admin) }
  let(:owner_user) { create(:user, :owner) }
  let(:other_user) { create(:user, name: '他のユーザー') }

  describe 'GET /users' do
    context 'ユーザーがオーナーの場合' do
      it 'すべてのユーザーが表示されること' do
        other_user
        sign_in owner_user
        get users_path
        expect(response).to have_http_status(:success)
        expect(response.body).to include(owner_user.email, other_user.email)
      end
    end

    context 'ユーザーが管理者の場合' do
      it 'ルートパスにリダイレクトされること' do
        sign_in admin_user
        get users_path
        expect(response).to redirect_to(root_path)
      end
    end

    context 'ユーザーが一般の場合' do
      it 'ルートパスにリダイレクトされること' do
        sign_in general_user
        get users_path
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'GET /users/:id' do
    context '自分のマイページの場合' do
      let(:general_user) { create(:user, name: '一般ユーザー') }
      let(:question_category) { create(:question_category, name: '基礎力確認問題') }
      let(:question1) { create(:question, question_category: question_category) }
      let(:question2) { create(:question, question_category: question_category) }
      let(:question3) { create(:question, question_category: question_category) }

      before { sign_in general_user }

      it '成績履歴がセッションごとに集計されて表示されること' do
        session_ts = 20_250_601_030_000
        { question1 => true, question2 => true, question3 => false }.each do |question, is_correct|
          create(:quiz_result, user: general_user, question_category: question_category, question: question,
                               is_correct: is_correct, session_ts: session_ts)
        end

        get user_path(general_user)
        expect(response).to have_http_status(:success)
        expect(response.body).to include('一般ユーザーさんのマイページ', '基礎力確認問題', '2025-06-01 12:00:00', '66.67%')
      end

      it '間違えた問題がある成績にだけ、やり直すボタンが表示されること' do
        create(:quiz_result, user: general_user, question_category: question_category, question: question1, is_correct: false, session_ts: 20_250_601_030_000)
        create(:quiz_result, user: general_user, question_category: question_category, question: question2, is_correct: true, session_ts: 20_250_602_030_000)

        get user_path(general_user)
        page = Capybara.string(response.body)
        expect(page).to have_button('間違えた問題だけやり直す', count: 1)
        expect(page).to have_css("form[action='#{retry_quiz_result_path(20_250_601_030_000)}'][method='post']")
      end

      it '自分のメモだけが表示されること' do
        create(:memo, user: general_user, question: question1, content: '自分のメモ')
        create(:memo, user: other_user, question: question1, content: '他人のメモ')

        get user_path(general_user)
        expect(response.body).to include('自分のメモ')
        expect(response.body).not_to include('他人のメモ')
      end

      it '内容が空のメモは表示されないこと' do
        create(:memo, user: general_user, question: question1, content: '')

        get user_path(general_user)
        expect(response).to have_http_status(:success)
        expect(response.body).not_to include('メモ削除')
      end
    end

    context '他のユーザーのマイページの場合' do
      it 'オーナーは表示できること' do
        sign_in owner_user
        get user_path(other_user)
        expect(response).to have_http_status(:success)
        expect(response.body).to include('他のユーザーさんのマイページ')
      end

      it 'オーナーでも、他のユーザーの成績にはやり直すボタンが表示されないこと' do
        question = create(:question)
        create(:quiz_result, user: other_user, question: question, question_category: question.question_category, is_correct: false,
                             session_ts: 20_250_601_030_000)
        sign_in owner_user

        get user_path(other_user)
        expect(response.body).to include('2025-06-01 12:00:00')
        expect(Capybara.string(response.body)).to have_no_button('間違えた問題だけやり直す')
      end

      it 'オーナーでも、他のユーザーのメモは見るだけで、編集・削除のボタンは表示されないこと' do
        create(:memo, user: other_user, content: '他人のメモ')
        create(:memo, user: owner_user, content: '自分のメモ')
        sign_in owner_user

        get user_path(other_user)
        expect(response.body).to include('他人のメモ')
        expect(Capybara.string(response.body)).to have_no_css('.memo-actions')

        get user_path(owner_user)
        expect(Capybara.string(response.body)).to have_css('.memo-actions .edit-memo-btn').and have_link('メモ削除')
      end

      it '管理者はルートパスにリダイレクトされること' do
        sign_in admin_user
        get user_path(other_user)
        expect(response).to redirect_to(root_path)
      end

      it '一般ユーザーはルートパスにリダイレクトされること' do
        sign_in general_user
        get user_path(other_user)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'GET /users/:id/edit' do
    context 'ユーザーがオーナーの場合' do
      it '役割の選択欄が表示されること' do
        sign_in owner_user
        get edit_user_path(other_user)
        expect(response).to have_http_status(:success)
        expect(Capybara.string(response.body)).to have_select('user[role]')
      end

      it '自分の編集ページでは、役割の選択欄が表示されないこと' do
        sign_in owner_user
        get edit_user_path(owner_user)
        expect(response.body).to include('自分の役割は変更できません')
        expect(Capybara.string(response.body)).not_to have_select('user[role]')
      end
    end

    context 'ユーザーが一般の場合' do
      before { sign_in general_user }

      it '自分の編集ページでは、役割の選択欄が表示されないこと' do
        get edit_user_path(general_user)
        expect(response).to have_http_status(:success)
        expect(Capybara.string(response.body)).not_to have_select('user[role]')
      end

      it '他のユーザーの編集ページでは、ルートパスにリダイレクトされること' do
        get edit_user_path(other_user)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'PATCH /users/:id' do
    context 'ユーザーがオーナーの場合' do
      it '他のユーザーの役割を変更できること' do
        sign_in owner_user
        patch user_path(other_user), params: { user: { role: 'admin' } }
        expect(response).to redirect_to(user_path(other_user))
        expect(other_user.reload).to be_admin
      end

      it 'ほかのオーナーがいても、自分の役割は変更できず、ほかの項目だけが更新されること' do
        create(:user, :owner)
        sign_in owner_user
        patch user_path(owner_user), params: { user: { name: '新しい名前', role: 'general' } }
        expect(owner_user.reload).to have_attributes(name: '新しい名前', role: 'owner')
      end

      it 'ほかのオーナーの役割を変更できること' do
        other_owner = create(:user, :owner)
        sign_in owner_user
        patch user_path(other_owner), params: { user: { role: 'general' } }
        expect(other_owner.reload).to be_general
      end
    end

    context 'ユーザーが管理者の場合' do
      it '自分の役割は変更できないこと' do
        sign_in admin_user
        patch user_path(admin_user), params: { user: { role: 'owner' } }
        expect(admin_user.reload).to be_admin
      end
    end

    context 'ユーザーが一般の場合' do
      before { sign_in general_user }

      it '自分の名前を変更できること' do
        patch user_path(general_user), params: { user: { name: '新しい名前' } }
        expect(response).to redirect_to(user_path(general_user))
        expect(flash[:notice]).to eq('ユーザー情報を更新しました。')
        expect(general_user.reload.name).to eq('新しい名前')
      end

      it '役割を送信しても無視され、ほかの項目だけが更新されること' do
        patch user_path(general_user), params: { user: { name: '新しい名前', role: 'owner' } }
        expect(general_user.reload).to have_attributes(name: '新しい名前', role: 'general')
      end

      it '入力内容に誤りがあるとき、更新されず編集ページが表示されること' do
        expect { patch user_path(general_user), params: { user: { name: '' } } }
          .not_to(change { general_user.reload.name })
        expect(response.body).to include('ユーザー編集')
        expect(flash.now[:alert]).to eq('更新に失敗しました。')
      end

      it '他のユーザーの情報は変更できないこと' do
        expect { patch user_path(other_user), params: { user: { name: '新しい名前' } } }
          .not_to(change { other_user.reload.name })
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'DELETE /users/:id' do
    before { other_user }

    context 'ユーザーがオーナーの場合' do
      before { sign_in owner_user }

      it '成績とメモごとユーザーを削除できること' do
        create(:quiz_result, user: other_user)
        create(:memo, user: other_user)

        expect { delete user_path(other_user) }
          .to change(User, :count).by(-1)
          .and change(QuizResult, :count).by(-1)
          .and change(Memo, :count).by(-1)
        expect(response).to redirect_to(users_path)
        expect(flash[:notice]).to eq('他のユーザー を削除しました。')
      end

      it 'ほかのオーナーがいても、どの経路でも自分は削除できないこと' do
        create(:user, :owner)
        [user_path(owner_user), user_registration_path].each do |path|
          expect { delete path }.not_to change(User, :count)
          expect(response).to redirect_to(user_path(owner_user))
          expect(flash[:alert]).to eq('オーナーは自分のアカウントを削除できません。')
        end
      end

      it '自分の削除ボタンだけが表示されないこと' do
        get users_path
        page = Capybara.string(response.body)
        expect(page).to have_link('削除', href: user_path(other_user))
        expect(page).not_to have_link('削除', href: user_path(owner_user))

        get user_path(owner_user)
        expect(Capybara.string(response.body)).not_to have_link('削除', href: user_path(owner_user))
      end

      it '削除に失敗したとき、エラーメッセージが表示されること' do
        allow_any_instance_of(User).to receive(:destroy).and_return(false)

        expect { delete user_path(other_user) }.not_to change(User, :count)
        expect(response).to redirect_to(users_path)
        expect(flash[:alert]).to eq('ユーザーの削除に失敗しました。')
      end
    end

    context 'ユーザーが一般の場合' do
      it '自分を削除できること' do
        [user_path(general_user), user_registration_path].each do |path|
          user = path == user_registration_path ? create(:user) : general_user
          sign_in user
          expect { delete path }.to change(User, :count).by(-1)
          expect(User.exists?(user.id)).to eq(false)
        end
      end

      it '他のユーザーは削除できないこと' do
        sign_in general_user
        expect { delete user_path(other_user) }.not_to change(User, :count)
        expect(response).to redirect_to(root_path)
      end
    end
  end
end
