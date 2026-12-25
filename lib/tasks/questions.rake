namespace :questions do
  desc '_csv/list.csv に書いたCSVを、まとめて登録・更新する'
  task import: :environment do
    import = BulkQuestionImport.new(ENV.fetch('DIR') { Rails.root.join('_csv') })
    abort "誤りがあるため、何も登録していません。\n#{import.errors.map { |e| "- #{e}" }.join("\n")}" if import.errors.any?

    db = ActiveRecord::Base.connection_db_config
    puts "接続先: #{Rails.env}（#{db.host || 'このPC'} / #{db.database}）", ''
    import.entries.each do |entry|
      state = entry.question_category ? '登録済み' : '新しい問題集'
      puts "#{entry.category_name} / #{entry.title}（#{entry.file}）"
      puts "  #{state}: 追加#{entry.added.size}問、更新#{entry.changed.size}問、変更なし#{entry.questions.size - entry.added.size - entry.changed.size}問"
      puts "  CSVにない問題が#{entry.only_registered.size}問あります（削除しません）" if entry.only_registered.any?
    end
    puts '', "一覧にないため登録しないファイル: #{import.unlisted_files.join(', ')}" if import.unlisted_files.any?

    targets = import.entries.select(&:changes?)
    next puts('', '変更はありません。') if targets.empty?

    print "\n#{targets.size}件の問題集を登録・更新します。よろしいですか？ [y/N] "
    next puts('中止しました。') unless $stdin.gets.to_s.strip.casecmp?('y')

    targets.each do |entry|
      entry.apply!
      puts "完了: #{entry.category_name} / #{entry.title}"
    end
  end
end
