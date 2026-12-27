import { setupMemoEditor } from 'memo_editor'; // 相対パス（./）にすると、本番環境で読み込めず画面が動かなくなる

document.addEventListener('turbo:load', function () {
  const body = document.querySelector('body');
  // 全ページで読み込まれるため、「問題と解説を見る」ページ（data-memo がある）以外では何もしない
  if (body.dataset.memo === undefined) return;

  const questionCategoryId = body.dataset.questionCategoryId;
  const questionId = body.dataset.questionId;

  // メモを編集するためのセットアップを呼び出し
  setupMemoEditor({ questionCategoryId, questionId, memo: body.dataset.memo });
});
