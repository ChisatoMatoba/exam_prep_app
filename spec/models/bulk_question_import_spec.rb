require 'rails_helper'

RSpec.describe BulkQuestionImport do
  let(:dir) { Dir.mktmpdir }
  let(:header) { "number,question_content,explanation,choices\n" }

  before do
    write('list.csv', "file,category,title\na.csv,Ruby,問題集A\nb.csv,Ruby,問題集B\n")
    write('a.csv', "#{header}1,問題1,解説1,\"ア~true,, イ~false\"\n2,問題2,解説2,ウ~true\n,,,\n備考,ここは取り込まれない,,\n")
    write('b.csv', "#{header}1,問題B,解説B,エ~true\n")
  end

  after { FileUtils.remove_entry(dir) }

  def write(name, text) = File.write(File.join(dir, name), text)
  def import = described_class.new(dir)
  def apply = import.entries.select(&:changes?).each(&:apply!)

  def contents(title)
    QuestionCategory.find_by!(name: title).questions.order(:number).map do |q|
      [q.number, q.content, q.explanation, q.choices.order(:id).pluck(:content, :is_correct)]
    end
  end

  describe '登録' do
    it '一覧のカテゴリとタイトルで登録され、空行より後は取り込まれないこと' do
      expect { apply }.to change(Category, :count).by(1).and change(QuestionCategory, :count).by(2)
      expect(Category.last.name).to eq('Ruby')
      expect(contents('問題集A')).to eq([[1, '問題1', '解説1', [['ア', true], ['イ', false]]], [2, '問題2', '解説2', [['ウ', true]]]])
      expect(contents('問題集B')).to eq([[1, '問題B', '解説B', [['エ', true]]]])
    end

    it '画面からのアップロードと同じ内容で登録されること' do
      apply
      uploaded = create(:question_category, name: '画面から')
      File.open(File.join(dir, 'a.csv')) { |file| Question.import(file, uploaded, false) }
      expect(contents('問題集A')).to eq(contents('画面から'))
    end

    it '登録済みのカテゴリと問題集があれば、そこに登録されること' do
      category = create(:category, name: 'Ruby')
      question_category = create(:question_category, category: category, name: '問題集A')
      create(:question_category, name: '問題集B') # 別のカテゴリにある同じ名前の問題集

      expect { apply }.to change(Category, :count).by(0).and change(QuestionCategory, :count).by(1)
      expect(question_category.questions.count).to eq(2)
    end
  end

  describe '2回目以降' do
    before { apply }

    it 'CSVが同じなら、何も変わらないこと' do
      expect(import.entries.map(&:changes?)).to eq([false, false])
    end

    it '違うところだけが更新され、メモと成績、CSVから消した問題は残ること' do
      question1, question2 = QuestionCategory.find_by!(name: '問題集A').questions.order(:number).to_a
      choice_ids = question1.choice_ids
      memo = create(:memo, question: question2)
      result = create(:quiz_result, question: question2, question_category: question2.question_category)
      write('a.csv', "#{header}1,問題1,解説を修正,\"ア~true,,イ~false\"\n2,問題2,解説2,\"ウ~false,,オ~true\"\n3,問題3,解説3,カ~true\n")
      write('b.csv', "#{header}5,問題5,解説5,キ~true\n")

      a, b = import.entries
      expect([a.added.size, a.changed.size, b.added.size, b.changed.size, b.only_registered]).to eq([1, 2, 1, 0, [1]])
      apply

      expect(contents('問題集A')).to eq([[1, '問題1', '解説を修正', [['ア', true], ['イ', false]]],
                                         [2, '問題2', '解説2', [['ウ', false], ['オ', true]]],
                                         [3, '問題3', '解説3', [['カ', true]]]])
      expect(question1.reload.choice_ids).to eq(choice_ids)
      expect([Memo.exists?(memo.id), QuizResult.exists?(result.id)]).to eq([true, true])
      expect(contents('問題集B').map(&:first)).to eq([1, 5])
    end
  end

  describe '誤りの確認' do
    it 'すべてのCSVの誤りが、まとめて報告されること' do
      write('list.csv', "file,category,title\na.csv,Ruby,問題集A\nb.csv,Ruby,問題集A\nnone.csv,Ruby,ない\nc.csv,,\n")
      write('a.csv', "#{header}1,問題,,ア~true\n2,問題,解説,ア~yes\nx,問題,解説,ア~true\n")
      write('b.csv', "#{header}1,問題,解説,ア~true\n1,問題,解説,ア~true\n")

      expect(import.errors).to contain_exactly(
        'a.csv 問題1: 問題文、解説、選択肢をすべて入力してください',
        'a.csv 問題2: 選択肢の保存に失敗しました: 選択肢が正解かどうか の値が不正です',
        'a.csv 問題x: 問題番号は半角の整数で入力してください',
        'b.csv 問題1: 問題番号が重複しています',
        'none.csv: ファイルがありません',
        'list.csv: file, category, title をすべて入力してください（c.csv,,）',
        'list.csv: 「Ruby / 問題集A」が重複しています'
      )
    end

    it '一覧がないとき、誤りとして報告されること' do
      FileUtils.rm(File.join(dir, 'list.csv'))
      expect(import.errors).to match([/list\.csv がありません/])
    end

    it '一覧に書いていないCSVがわかること' do
      write('test.csv', header)
      expect(import.unlisted_files).to eq(['test.csv'])
    end
  end
end
