require 'csv'

# フォルダにある複数のCSVを、一覧（list.csv）に書いたカテゴリ・タイトルの問題集へまとめて登録する。
# 何度実行しても、CSVと違うところだけを更新する。離れた場所にあるDBでも短時間で終わるよう、問題集ごとにまとめて書き込む。
class BulkQuestionImport
  LIST_FILE = 'list.csv'.freeze

  # 問題集1つ分の登録内容
  class Entry
    attr_reader :file, :category_name, :title, :questions

    def initialize(file, category_name, title, questions)
      @file = file
      @category_name = category_name
      @title = title
      @questions = questions
    end

    def question_category
      @question_category ||= QuestionCategory.joins(:category).find_by(name: title, categories: { name: category_name })
    end

    def registered = @registered ||= question_category ? question_category.questions.includes(:choices).index_by(&:number) : {}
    def added = questions.reject { |q| registered.key?(q[:number]) }
    def changed = questions.select { |q| registered.key?(q[:number]) && differs?(registered[q[:number]], q) }
    # CSVにない問題は、画面からのアップロードと同じく削除しない
    def only_registered = registered.keys - questions.pluck(:number)
    def changes? = question_category.nil? || added.any? || changed.any?

    def apply!
      ApplicationRecord.transaction do
        @question_category ||= Category.find_or_create_by!(name: category_name).question_categories.create!(name: title)
        update_changed
        insert_added
      end
      @registered = nil
    end

    private

    def differs?(question, attributes)
      question.content != attributes[:content] || question.explanation != attributes[:explanation] || choices_differ?(question, attributes)
    end

    def choices_differ?(question, attributes)
      question.choices.sort_by(&:id).map { |c| { content: c.content, is_correct: c.is_correct } } != attributes[:choices]
    end

    def update_changed
      changed.each do |attributes|
        question = registered[attributes[:number]]
        question.update!(attributes.slice(:content, :explanation))
        next unless choices_differ?(question, attributes)

        question.choices.destroy_all
        insert_choices([attributes], { question.number => question.id })
      end
    end

    # 値の確認は、読み込むときに済ませている
    def insert_added
      rows = added
      return if rows.empty?

      question_category.questions.insert_all!(rows.map { |q| q.slice(:number, :content, :explanation) }) # rubocop:disable Rails/SkipsModelValidations
      insert_choices(rows, question_category.questions.where(number: rows.pluck(:number)).pluck(:number, :id).to_h)
    end

    def insert_choices(rows, question_ids)
      choices = rows.flat_map { |q| q[:choices].map { |c| c.merge(question_id: question_ids.fetch(q[:number])) } }
      Choice.insert_all!(choices) # rubocop:disable Rails/SkipsModelValidations
    end
  end

  attr_reader :entries, :errors

  # 1件でも誤りがあれば何も登録しないよう、先にすべてのCSVを読んで確認する
  def initialize(dir)
    @dir = Pathname(dir)
    @errors = []
    @entries = read_list
    duplicated = @entries.map { |e| [e.category_name, e.title] }.tally.select { |_, count| count > 1 }.keys
    duplicated.each { |names| @errors << "#{LIST_FILE}: 「#{names.join(' / ')}」が重複しています" }
  end

  def unlisted_files = @dir.glob('*.csv').map { |path| path.basename.to_s }.sort - [LIST_FILE] - @listed_files

  private

  def read_list
    @listed_files = []
    list = @dir.join(LIST_FILE)
    return add_error("#{list} がありません") unless list.exist?

    CSV.read(list, headers: true).filter_map do |row|
      file, category_name, title = row.values_at('file', 'category', 'title').map { |v| v.to_s.strip }
      @listed_files << file
      if [file, category_name, title].any?(&:empty?)
        add_error("#{LIST_FILE}: file, category, title をすべて入力してください（#{row.to_s.strip}）")
        next
      end

      Entry.new(file, category_name, title, read_questions(file))
    end
  end

  def read_questions(file)
    path = @dir.join(file)
    return add_error("#{file}: ファイルがありません") unless path.file?

    questions = []
    Question.each_csv_row(path) { |row| questions << parse_question(file, row) }
    add_error("#{file}: 問題がありません") if questions.empty?
    questions.compact.pluck(:number).tally.each { |number, count| add_error("#{file} 問題#{number}: 問題番号が重複しています") if count > 1 }
    questions.compact
  rescue CSV::MalformedCSVError => e
    add_error("#{file}: CSVのフォーマットが不正です: #{e.message}")
  end

  def parse_question(file, row)
    number, content, explanation, choices = row.values_at('number', 'question_content', 'explanation', 'choices')
    raise '問題番号は半角の整数で入力してください' unless number.to_s.strip.match?(/\A\d+\z/)
    raise '問題文、解説、選択肢をすべて入力してください' if [content, explanation, choices].any?(&:blank?)

    { number: number.to_i, content: content, explanation: explanation, choices: choices.split(',,').map { |text| Question.parse_choice(text) } }
  rescue RuntimeError => e
    add_error("#{file} 問題#{number}: #{e.message}")
    nil
  end

  def add_error(message)
    @errors << message
    []
  end
end
