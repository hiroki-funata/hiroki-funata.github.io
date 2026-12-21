# 研究者サイト：日英共通データ版

## 公開方法は以前と同じ

ファイルをGitHubにアップロードすると、GitHub Actionsが `quarto render` を実行して公開します。Python、事前生成、追加コマンドは不要です。今回はGitHub側を変更していません。

## 今回の差し替え

1. all-data-site.zipを解凍します。
2. all-data-siteフォルダの**中身**をリポジトリの一番上へアップロードし、同名ファイルを上書きします。ZIPや親フォルダ自体はアップロードしません。
3. data/、filters/、assets/contact.js、_quarto.yml、日英6個の.qmdを含め、一式を同時に反映します。
4. Actionsの成功を確認し、公開ページを再読み込みします。

同梱の `.github/workflows/publish.yml` は従来のものと同じです。現在の正しいワークフローを変更する必要はありません。隠しフォルダはFinderで Command + Shift + . で表示できます。

旧 scripts/、_includes/、docs/ が残っていても今回の設定からは呼び出しません。_site/は生成結果なので編集・アップロード不要です。

## 今後の編集先

| 内容 | ファイル |
|---|---|
| 氏名・所属・身分・研究室・教員・ORCID・写真パス | data/profile.json |
| トップの見出し・紹介文・図・ボタン | data/home.json |
| 研究説明・研究項目・使用ソフトウェア | data/research.json |
| 連絡先の文章・メール | data/contact.json |
| 発表・受賞・著者 | data/publications.json |
| ナビゲーション・ページタイトル・検索説明・各種ラベル | data/site.json |
| 色・余白・写真の大きさなど | assets/styles-v2.css |

通常はJSONだけを編集してアップロードします。画像を差し替える場合はassets/に画像をアップロードし、profile.jsonのphoto.path等を変更します。画像パスはassets/から指定します。

## 日英の文章と共通情報

`ja`に日本語、`en`に英語を書きます。自動翻訳は行わないため、文章を変更する際は両方を更新してください。ORCID・URL・画像パス・ソフトウェア名など共通項目は一度だけ記入します。

`${profile.name}`、`${profile.status}`などは別の共通項目への参照です。そのまま残すことでプロフィールの変更が紹介文や検索用情報にも反映されます。本人の著者データにある `"profile": true` はprofile.jsonの氏名を使用する指定です。

JSONの文章は通常のテキストです。HTMLやMarkdownの装飾は解釈しません。引用符・括弧・カンマを維持し、配列末尾には余計なカンマを付けないでください。

メールはcontact.jsonのemail.userとemail.domainに分けて保存します（@は入れません）。共通JavaScriptが表示時に結合します。JavaScript無効時には(at)表示になります。

.qmdは言語とページの指定だけを持ち、本文は共通データから生成されます。本文を.qmdに追記しても反映されません。配置を変える場合はfilters/site-content.luaを、業績の表示形式はfilters/publications.luaを編集します。

## JSONで業績を追加・修正

- `authors`：著者IDに対する日英の氏名。本人のIDは`funata`です。
- `entries`：業績一覧。既存項目をひとまとまりコピーして、重複しない`id`に変更します。
- `date`：`YYYY-MM`。新しい順・年別に自動表示します。査読付き論文は任意で `published_on`（`YYYY-MM-DD`）を追加すると公開日まで表示されます。
- `open_access:true`：査読付き論文に Open Access を表示します。公開済みの `article` はトップページの最新情報にも新しい順に最大3件表示され、日英の業績ページへリンクします。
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


## ビルド・検索設定

```sh
quarto render
```

Quarto 1.11.9で確認。フィルターはQuarto同梱のLuaで動きます。日英6ページ、sitemap.xml、検索用情報を生成します。公開URLは_quarto.ymlのwebsite.site-urlで管理します。URLを変える場合はrobots.txtも更新してください。

Search Consoleの認証タグ、白とネイビーのCSS、写真と図を維持しています。SNS共有画像はassets/social-card.pngです。画像内の文字はJSON変更では変わらないため、必要なら画像自体を差し替えてください。

## 掲載情報

最新の編集を引き継ぎ、発表5件・受賞1件を収録しています。削除済みの4月の発表や発表欄の資料リンク、VASPは復活させていません。受賞欄の研究室リンクは維持しています。英語研究紹介の旧バンド構造の記述は、日本語に合わせて分極・電荷移動へそろえました。

未確認の共著者・発表番号は補っていません。未公開情報は公開リポジトリのJSONにも書かないでください。
