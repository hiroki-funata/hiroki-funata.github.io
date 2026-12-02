# Hiroki Funata — researcher website

Quartoで構築した日英の個人サイト。白・濃紺のデザイン、写真、現在のM2の身分を維持しています。

## ページを編集する

- `index.qmd` / `en/index.qmd`：プロフィール・連絡先
- `research.qmd` / `en/research.qmd`：研究紹介
- `publications.qmd` / `en/publications.qmd`：研究業績ページの枠（各業績はここに書かない）
- `assets/styles-v2.css`：現在の共通デザイン。旧`styles.css`は未使用。
- `assets/profile.jpg`：プロフィール写真。`.portrait-frame`で丸く表示。
- `assets/contact.js`：メールアドレスのuser/domainを一元管理。HTMLには(at)の代替表示を残す。JavaScript実行後にmailtoリンクへ置換。これは完全なスパム防止策ではありません。

## 業績を追加する

**`data/publications.json`だけを更新**すると、次のビルド時に日英両方へ反映されます。

1. 必要なら`authors`に著者IDと`ja`/`en`の氏名を追加。
2. `entries`に既存項目をコピーし、重複しない`id`（半角小文字・数字・ハイフン）を付ける。
3. `date`は`YYYY-MM`。`title.ja`/`title.en`、`event.ja`/`event.en`を記入。
4. `authors`は公式資料の順番の著者ID。全著者未確認なら`authors_complete:false`とし、`presenter`に確認できる発表者を指定。この場合は発表者のみ表示。
5. `presentation_type`は`poster`（ポスター）、`oral`（口頭）、`invited`（招待）。`number`、`doi`は未確認なら`null`。`urls`は確認済みの公開URLと日英のリンク名。
6. `category`は`presentation`、`article`（査読付き論文）、`preprint`、`grant`。発表以外は`venue`に日英の誌名・助成機関名を入れる（`event`は空にするか省略）。分類はデータがある時だけ表示。
7. 受賞は`awards`に追加し、`presentation_id`で対象発表へ関連づける。発表側の`award_id`にも賞のIDを設定。発表欄と受賞欄の両方に自動表示。
8. 確認済みで公開可能な項目のみ`public:true`にする。

件数、年別表示、新しい順への並び替え、本人名の太字、日英の表示は自動です。`_includes/publications-*.qmd`は生成ファイルなので直接編集しません。英訳には`title_en_status:"translation"`と記録しています。公式英語題目を確認した場合に更新できます。

**未公開論文・機密情報はこの公開リポジトリに入れないでください。** `public:false`はページに出さないための仕組みで、公開リポジトリ内の情報を非公開にするものではありません。

著者表記の本人確認・情報源・未確認事項は`docs/verification.md`を参照。

## ビルドと確認

Python 3.9以降（標準ライブラリのみ）とQuarto 1.11.9を使用。

```sh
python3 scripts/generate_publications.py
quarto render
python3 scripts/check_site.py
```

通常は`quarto render`のpre-renderで業績を再生成します。新規クローンには生成済みincludeも含めています。includeを削除した場合は最初のコマンドで再生成してください。

`post-render`の`scripts/finalize_site.py`が以下を自動生成します。

- canonical、日英hreflang、Person構造化データ
- OGP/Twitterカード（`assets/social-card.png`、1200×630）
- 6ページと日英の対応を含む`sitemap.xml`
- CSS/JSの内容に応じたURLバージョン（古いキャッシュ対策）

ページ追加時は`_quarto.yml`のrenderリスト、`scripts/finalize_site.py`と`check_site.py`のページ一覧も更新してください。`_site`は出力先で、直接編集しません。

## GitHub Pagesへ公開

`main`への変更で`.github/workflows/publish.yml`がビルド、検証、公開します。PagesのSourceはGitHub Actions。失敗した検証では公開されません。

GitHubのブラウザで編集する場合も、JSONデータを保存すれば自動更新されます。ローカル編集では上の確認コマンドを実行してから変更をpushします。

## Google Search Console

所有権確認タグは`_quarto.yml`に保持しています。既存の確認済みプロパティを使います。

1. Search Consoleで`https://hiroki-funata.github.io/`のプロパティを選択。
2. 「サイトマップ」に`sitemap.xml`を入力して送信（未送信の場合）。
3. 「URL検査」で日本語・英語トップページを調べ、必要に応じてインデックス登録をリクエスト。

検索への登録・表示時期を保証するものではありません。公開後の実データはSearch Consoleで確認してください。
