import { setupMemoEditor } from 'memo_editor'; // 相対パス（./）にすると、本番環境で読み込めず画面が動かなくなる

document.addEventListener('turbo:load', function () {
  const body = document.querySelector('body');
  const questionCategoryId = body.dataset.questionCategoryId;
  const questionId = body.dataset.questionId;

  // メモを編集するためのセットアップを呼び出し
  setupMemoEditor({ questionCategoryId, questionId, memo: body.dataset.memo });
});
