# 研究者個人サイト：従来のアップロード手順＋JSON一元管理

## 変更点

公開方法は以前と同じです。ファイルを編集してGitHubにアップロードすると、既存と同じGitHub Actionsが `quarto render` を実行し、Pagesに公開します。

業績の一元管理は `data/publications.json` に残しています。Quartoに同梱されたLuaで読み込むため、Pythonのインストール・実行、事前生成、事後処理は不要です。`filters/publications.lua`は通常編集しません。

## 最初の差し替え

1. ZIPを解凍し、`quarto-json-upload-site`フォルダを開きます。
2. **フォルダ自体ではなく中身**をGitHubリポジトリの一番上へアップロードし、同名ファイルを上書きします。ZIPそのものはアップロードしません。
3. `_quarto.yml`、`filters/`、`data/`、日英の`publications.qmd`を含め、ソース一式を反映してください。
4. **`.github/workflows/publish.yml`も必ず差し替えます。** Finderで隠しフォルダを表示するには `⌘ + Shift + .` を押します。難しい場合は、別添の `publish.yml` を開いて全文をコピーし、GitHubで既存の `.github/workflows/publish.yml` を開いて編集し、全文を置き換えて保存してください。
5. GitHub Actionsが成功したら公開ページを再読み込みします。PagesのSourceは以前と同じGitHub Actionsのままです。

このworkflowはPython処理を追加する前の版と同じです。旧 `scripts/`、`_includes/`、`docs/` がGitHubに残っても呼び出しません。削除不要です。`data/`は今回も使用するので残してください。旧READMEも今回のREADMEで上書きします。

## 普段の編集箇所

|内容|編集ファイル|
|---|---|
|業績・受賞（日英共通）|`data/publications.json`|
|日本語プロフィール・写真・連絡先|`index.qmd`|
|英語プロフィール・写真・連絡先|`en/index.qmd`|
|研究紹介|`research.qmd` / `en/research.qmd`|
|研究業績ページの見出し等|`publications.qmd` / `en/publications.qmd`|
|見た目・写真の丸い表示|`assets/styles-v2.css`|
|メールアドレス|`assets/contact.js`のuser/domain（代替(at)表記は日英index.qmd）|

## JSONで業績を追加・修正

- `authors`：著者IDに対する日英の氏名。本人のIDは`funata`です。
- `entries`：業績一覧。既存項目をひとまとまりコピーして、重複しない`id`に変更します。
- `date`：`YYYY-MM`。新しい順・年別に自動表示します。
- `title`と`event`：`ja`が日本語、`en`が英語。
- `authors`：著者IDを正式な著者順に並べます。
- `authors_complete:false`：全共著者が不明な場合。`presenter`の氏名だけを「発表者」として表示します。
- `presentation_type`：`poster`（ポスター）、`oral`（口頭）、`invited`（招待）。
- `number`：発表番号。不明なら`null`。
- `urls`：リンクが不要なら`[]`。追加するときは下記の形式です。
- `doi`：`10.`から始まるDOI文字列。不明・不要なら`null`。
- `award_id`：関連する受賞のID。受賞なしなら`null`。
- `awards`：受賞情報。`presentation_id`を対象発表のIDと一致させます。
- `public:true`：サイトに表示。`false`は表示から除外しますが、公開GitHub内の情報は非公開になりません。未公開論文・機密情報はファイルに記入しないでください。
- `category`：`presentation`、`article`、`preprint`、`grant`。発表以外は誌名や助成機関を`venue:{"ja":"...","en":"..."}`に記載し、`event`を省略します。空の分類は表示しません。

リンク1件の例（`urls`の配列内に入れる要素）：

```json
{
  "url": "https://example.org/program",
  "label": {"ja": "プログラム", "en": "Program"}
}
```

**JSONは括弧・カンマも必要です。** 配列の最後の項目の後にはカンマを付けません。ファイル末尾にある `]` と `}` も削除しないでください。今回、欠けていた末尾の括弧は修復済みです。

`publications.qmd`内の`.publications-data`の枠は業績の表示場所です。業績本文をここへ書いても一元管理されないため、本文はJSON側を編集してください。

## ビルド

Quarto 1.11.9で、以前と同じコマンドのみです。

```sh
quarto render
```

- Python、pre-render/post-render、独自の追加ビルドコマンドはありません。
- JSONからの日英表示・件数集計はQuartoのフィルター内で行います。
- `sitemap.xml`はQuarto標準機能が生成します。
- 検索用メタ情報、Search Console認証タグ、メール表示、写真は維持しています。
- `_site/`は出力先で、編集・アップロードは不要です。

## 収録内容

最新のGitHubでの編集を尊重し、発表5件・受賞1件を収録。4月の発表と発表欄の資料リンクは復活させていません。受賞欄の研究室報告リンクは残しています。Sinha・栁澤の訂正、本人名の太字、受賞表記を維持しました。

理工マスターズの全共著者・発表番号は未確認のため、発表者として記載。英語題目・一部会合名は説明訳です。
