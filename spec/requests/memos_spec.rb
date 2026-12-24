require 'rails_helper'

RSpec.describe 'Memos', type: :request do
  let(:user) { create(:user) }
  let(:question) { create(:question) }
  let(:path) { question_category_question_memo_path(question.question_category, question) }

  before { sign_in user }

  describe 'PATCH /question_categories/:question_category_id/questions/:question_id/memo' do
    context 'メモがまだない場合' do
      it '自分のメモが作成されること' do
        expect { patch path, params: { memo_content: '新しいメモ' }, as: :json }.to change(user.memos, :count).by(1)
        expect(response.parsed_body).to eq('success' => true)
        expect(question.memo_content(user)).to eq('新しいメモ')
      end
    end

    context 'メモがすでにある場合' do
      before { create(:memo, user: user, question: question, content: '元のメモ') }

      it 'メモが更新されること' do
        expect { patch path, params: { memo_content: '更新後のメモ' }, as: :json }.not_to change(Memo, :count)
        expect(question.memo_content(user)).to eq('更新後のメモ')
      end

      it '内容が空のとき、空文字で保存されること' do
        patch path, params: { memo_content: '' }, as: :json
        expect(response.parsed_body).to eq('success' => true)
        expect(question.memo_content(user)).to eq('')
      end

      it '保存に失敗したとき、success=falseを返すこと' do
        allow_any_instance_of(Memo).to receive(:update).and_return(false)

        patch path, params: { memo_content: '更新後のメモ' }, as: :json
        expect(response.parsed_body).to eq('success' => false)
        expect(question.memo_content(user)).to eq('元のメモ')
      end
    end

    context '他のユーザーのメモがある場合' do
      it '他のユーザーのメモは変更されないこと' do
        other_memo = create(:memo, question: question, content: '他人のメモ')

        patch path, params: { memo_content: '自分のメモ' }, as: :json
        expect(other_memo.reload.content).to eq('他人のメモ')
        expect(question.memo_content(user)).to eq('自分のメモ')
      end
    end
  end

  describe 'DELETE /question_categories/:question_category_id/questions/:question_id/memo' do
    before { create(:memo, user: user, question: question) }

    context 'ユーザーが一般の場合' do
      it '自分のメモだけが削除されること' do
        other_memo = create(:memo, question: question)

        delete path
        expect(response).to redirect_to(user_path(user))
        expect(flash[:notice]).to eq('メモが正常に削除されました。')
        expect(question.memos).to contain_exactly(other_memo)
      end

      it '削除に失敗したとき、エラーメッセージが表示されること' do
        allow_any_instance_of(Memo).to receive(:destroy).and_return(false)

        expect { delete path }.not_to change(Memo, :count)
        expect(response).to redirect_to(user_path(user))
        expect(flash[:alert]).to eq('メモの削除に失敗しました。')
      end
    end

    context 'ユーザーがオーナーの場合' do
      let(:user) { create(:user, :owner) }

      it '自分のメモを削除できること' do
        expect { delete path }.to change(user.memos, :count).by(-1)
        expect(response).to redirect_to(user_path(user))
      end
    end
  end
end
