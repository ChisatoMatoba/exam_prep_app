# 問題集アプリ

[![RSpec Tests](https://github.com/ChisatoMatoba/exam_prep_app/actions/workflows/rspec_tests.yml/badge.svg?branch=main)](https://github.com/ChisatoMatoba/exam_prep_app/actions/workflows/rspec_tests.yml)
[![Release](https://img.shields.io/github/v/release/ChisatoMatoba/exam_prep_app)](https://github.com/ChisatoMatoba/exam_prep_app/releases)
![Ruby](https://img.shields.io/badge/Ruby-3.4-CC342D?logo=ruby&logoColor=white)
![Rails](https://img.shields.io/badge/Rails-8.1-D30001?logo=rubyonrails&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-8-4479A1?logo=mysql&logoColor=white)
![Bootstrap](https://img.shields.io/badge/Bootstrap-5.3-7952B3?logo=bootstrap&logoColor=white)

さまざまな試験の対策に使える、選択式の問題集アプリです。csvファイルで問題を登録し、解いた成績と自分のメモを残しながら学習できます。

問題一覧 | 解答・解説・メモ
-- | --
![問題一覧ページ](docs/images/question_list.png) | ![解答後に正解・解説・メモが表示されたページ](docs/images/answer.png)

※画面の問題は、撮影用のサンプルです。

## 主な機能
- **csvファイルで問題を登録**: 画面から1ファイルずつ、またはコマンドで複数ファイルをまとめて登録できます
- **順番どおり・ランダムの出題**: 正解が複数ある問題にも対応しています
- **Markdown表示**: 問題文・選択肢・解説に、コードやリンク、箇条書きを使えます
- **問題ごとのメモ**: 解説を読んで調べたことを書き足し、マイページで見返せます
- **成績の記録**: 過去の成績と、一問ごとの正誤を確認できます
- **間違えた問題のやり直し**: 過去の成績から、そのときに間違えた問題だけを解き直せます
- **役割による権限管理**: owner・admin・generalの3種類で、できることを分けています

## インストール
1. このリポジトリをCloneして利用して下さい。
2. 問題と正解のデータセット(csvファイル)は公開していません。自身で用意するか、アプリ作者と知り合いの方は個人的に問い合わせて下さい。

### セットアップ
事前に、Ruby（バージョンは[.ruby-version](.ruby-version)を参照）とMySQLを用意して下さい。

(1) gemをインストール
```bash
bundle install
```

(2) 環境変数を設定
```bash
cp .env.example .env
```

`.env` に以下を記入します。

変数名 | 内容
-- | --
DATABASE_PASSWORD | MySQLのrootユーザーのパスワード
OWNER_EMAIL | 最初に作成されるownerのメールアドレス（ALLOWED_EMAIL_DOMAINと同じドメインにする）
OWNER_PASSWORD | ownerのパスワード（12文字以上）
OWNER_NAME | ownerの名前
ALLOWED_EMAIL_DOMAIN | 登録を許可するメールアドレスのドメイン（例: `@example.com`）。未設定だと誰も登録できません
BASIC_AUTH_USER | アプリを開くときに入力する、全員共通のID（Basic認証）
BASIC_AUTH_PASSWORD | 同じく全員共通のパスワード。推測されないよう、長いランダムな文字列にする

`BASIC_AUTH_USER` と `BASIC_AUTH_PASSWORD` は、本番環境では必須です（未設定だと誰もアクセスできません）。開発環境では、空のままにすると共通ID・パスワードの入力を省略できます。

MySQLには、rootユーザーで `/tmp/mysql.sock` に接続します。環境が異なる場合は[config/database.yml](config/database.yml)を変更して下さい。

(3) データベースを作成（ownerユーザーも作成されます）
```bash
bin/rails db:prepare
```

(4) サーバーを起動し、 http://localhost:3000 にアクセス
```bash
bin/rails server
```

### 本番環境
[Dockerfile](Dockerfile)から作ったイメージで動かします。DBはMySQL互換で、暗号化通信（TLS）ができるものが必要です。起動時に、DBの作成・更新とownerユーザーの作成も行われます。

次の環境変数を、サーバー側で設定します。URLやパスワードは、このリポジトリには書かないで下さい。

変数名 | 内容
-- | --
SECRET_KEY_BASE | ログイン情報などの保護に使う鍵。`bin/rails secret` で作成する
DATABASE_HOST / DATABASE_PORT | DBの接続先（ポートは省略すると4000）
DATABASE_USERNAME / DATABASE_PASSWORD | DBのユーザー名とパスワード
DATABASE_NAME | DBの名前（省略すると `exam_prep_app_production`）
OWNER_EMAIL / OWNER_PASSWORD / OWNER_NAME | 上の表と同じ
ALLOWED_EMAIL_DOMAIN | 上の表と同じ
BASIC_AUTH_USER / BASIC_AUTH_PASSWORD | 上の表と同じ。未設定だと誰もアクセスできません

ヘルスチェックにはHTTPのパスを指定せず、ポートに接続できるかどうかで判定して下さい。HTTPのアクセスは、共通ID・パスワードがないとすべて拒否されます。

## 使い方
### 1. ユーザー登録
成績管理のために必要です。

### 2. 問題作成
(1) 問題一覧ページからカテゴリを作成（ownerのみ）

(2) 問題一覧ページから、カテゴリの中に問題集を作成（owner・adminのみ）

(3) 問題集詳細ページからアクセスできる[CSVアップロードガイドライン](app/views/home/csv_upload_guidelines.html.erb)を参考に、csvファイルを用意してアップロードして下さい。

(4) 問題を修正するときは、csvファイルを直して「上書き」でアップロードし直して下さい。間違ったファイルをアップロードしたときは、問題集詳細ページの「問題を全て削除」（ownerのみ）で空にしてからやり直せます。全員の成績とメモも一緒に削除されます。

問題集のタイトルは、問題集詳細ページで変更できます（owner・adminのみ）。

#### 複数のcsvファイルをまとめて登録する
サーバーを動かす人向けの方法です。`_csv` フォルダにcsvファイルを置き、登録先を `_csv/list.csv` に書きます（どちらもgitの管理外です）。

```csv
file,category,title
sample_1.csv,カテゴリ名,問題集のタイトル1
sample_2.csv,カテゴリ名,問題集のタイトル2
```

```bash
bin/rails questions:import
```

- 登録する内容が表示され、`y` と答えるまでは何も登録されません。
- カテゴリと問題集は、なければ作成されます。すでにあれば、csvファイルと違う問題だけが更新され、メモと成績は残ります。
- csvファイルに誤りが1つでもあれば、何も登録されません。すべての誤りが、ファイル名・問題番号・理由つきで表示されます。
- 画面で問題集のタイトルを変えたときは、`list.csv` も同じタイトルに直して下さい。違っていると、別の問題集として登録されます。

### 3. 問題を解く
(1) 1問目から順に解くか、ランダムで解くかを選べます

(2) 問題を解く

(3) 解答・解説を読む → **自分なりに追加学習してメモを追記出来ます**

(4) 最後まで解き終える or 中断する

(5) 結果を確認できます

(6) 結果ページの「間違えた問題だけやり直す」から、不正解だった問題だけを続けて解き直せます。やり直した結果も、新しい成績として記録されます

### 4. 過去の結果を見る（マイページ）
- 過去の成績を見ることが出来ます
- タイトルをクリックすると、一問ごとの正誤やその解説を見ることが出来ます
- 「間違えた問題だけやり直す」から、そのときに不正解だった問題だけを解き直せます（自分の成績のみ）
- 不正解の問題の解説を見たり、追加学習結果をメモすることで、知識の定着が期待出来ます
- メモ一覧を見ることが出来ます

### 5. パスワードを忘れたとき
メールは送信されません。ownerに連絡し、ユーザー管理ページで発行した再設定用リンク（6時間有効・1回限り）を受け取って下さい。

## ユーザーの役割による機能制約
役割 | カテゴリ管理 | 問題集管理 | メモ・成績閲覧 | ユーザー管理
-- | -- | -- | -- | --
owner | ○ | ○（問題集・問題の削除も） | 全員分可 | 一覧・削除・編集・パスワード再設定用リンクの発行○
admin | × | ○（削除×） | 自分のみ | ×
general | × | × | 自分のみ | ×

ownerは常に1人以上必要です。自分の役割変更や自分の削除はできないため、ownerを交代するときは、先に別の人をownerにして、その人に変更してもらって下さい。

## 設計情報
### 画面遷移、フローチャート
```mermaid
flowchart TB
  node_4["TOPページ"]
  node_5["問題一覧"]
  node_6("問題を解く")
  node_7{"ランダムで解く？"}
  node_8("問題をランダムに並び替え")
  node_9("問題順そのまま")
  node_10["問題・回答・解説・メモを追記"]
  node_11{"最後の問題？"}
  node_12["成績（正否一覧）"]
  node_13["問題集詳細"]
  node_14("問題作成")
  node_15["マイページ（成績履歴）"]
  node_16["問題ごとの正解と解説"]
  node_17["ログイン/ユーザー登録"]
  node_4 --> node_5
  node_5 --> node_6
  node_6 --> node_7
  node_7 --"Yes"--> node_8
  node_7 --"No"--> node_9
  node_8 --> node_10
  node_9 --> node_10
  node_10 --> node_11
  node_11 --"No"--> node_10
  node_11 --"Yes"--> node_12
  node_5 --> node_13
  node_13 --> node_14
  node_4 --> node_15
  node_15 --> node_12
  node_12 --> node_16
  node_12 --"間違えた問題だけやり直す"--> node_10
  node_15 --"間違えた問題だけやり直す"--> node_10
  node_4 --> node_17
```

### ER図
```mermaid
erDiagram
    USERS {
        string name
        string email
        string password
        int role
    }
    CATEGORIES {
        string name
    }
    QUESTION_CATEGORIES {
        string name
        int category_id
    }
    QUESTIONS {
        int number
        text content
        text explanation
        int question_category_id
    }
    CHOICES {
        text content
        boolean is_correct
        int question_id
    }
    QUIZ_RESULTS {
        json selected
        json correct
        boolean is_correct
        bigint session_ts
        int user_id
        int question_category_id
        int question_id
    }
    MEMOS {
        text content
        int user_id
        int question_id
    }

    USERS ||--o{ QUIZ_RESULTS : "has"
    USERS ||--o{ MEMOS : "has"
    CATEGORIES ||--o{ QUESTION_CATEGORIES : "has"
    QUESTION_CATEGORIES ||--o{ QUESTIONS : "has"
    QUESTIONS ||--o{ CHOICES : "has"
    QUESTIONS ||--o{ MEMOS : "has"
    QUESTION_CATEGORIES ||--o{ QUIZ_RESULTS : "has"
    QUESTIONS ||--o{ QUIZ_RESULTS : "has"
```
