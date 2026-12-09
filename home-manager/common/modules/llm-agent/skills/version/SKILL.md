---
name: version
description: ソフトウェアのバージョンを決めて固定する。新しいパッケージ、ライブラリ、ツール、GitHub Actionsのaction、Dockerイメージ、flakeのinputを入れるとき、既にあるもののバージョンを上げるとき、またはユーザーが「入れて」「導入して」「アップデートして」「バージョンを上げて」と言ったときに、ユーザーがバージョンに触れなくても必ず使う。Picks and pins versions when adding or updating software.
---

# バージョンを決めて固定する

## 最新版を調べる

入れるときも上げるときも毎回調べる。手元の知識や、ほかのリポジトリで使っているバージョンを当てにしない。

- 調べる先
    - GitHubのリリース
        - `gh release list -R <owner>/<repo>`
        - `gh api repos/<owner>/<repo>/releases`
    - GitHubのタグ
        - `gh api repos/<owner>/<repo>/tags`
    - パッケージのレジストリ
        - npm
        - PyPI
        - crates.io
        - Docker Hub
        - ghcr.io
    - nixpkgs
        - 使うチャンネルのブランチのコミット
- 調べること
    - バージョン番号
    - 上流がリリースした日時
    - セキュリティの修正の有無

## バージョンを選ぶ

- 使うバージョン
    - リリースから3日以上経ったもののうち、最も新しいもの
    - セキュリティの修正を含むものは、リリースから3日以内でも使う
        - 直す脆弱性をリリースノートかアドバイザリで確かめる
- プレリリース
    - 使わない
        - alpha
        - beta
        - rc
        - nightly
- メジャーバージョン
    - 上げる
    - CIが通ったのを `gh pr checks <PR>` で確かめてからマージする
    - CIが落ちたとき
        - 破壊的変更に合わせてコードを直す
    - 直せないとき
        - ユーザーに聞く

## ハッシュで固定する

| 対象 | 書き方 |
|---|---|
| GitHub Actionsのaction | `uses: <owner>/<repo>@<commit-sha> # vX.Y.Z` |
| Dockerイメージ | `<image>:<version>@sha256:<digest>` |
| Nixの `fetchurl` などのfetcher | `url` と `hash` |
| flakeのinput | `flake.lock` のrevとnarHash |
| npm、pip、cargoなどの依存 | バージョンを `=` で書き、ハッシュを持つlockファイルをコミットする |

- コミットのSHAの取り方
    - `gh api repos/<owner>/<repo>/commits/<tag> --jq .sha`
    - 注釈付きタグでもタグが指すコミットのSHAを使う
- Dockerイメージのdigestの取り方
    - `docker buildx imagetools inspect <image>:<version>`
    - マルチプラットフォームのイメージではmanifest listのdigestを使う
- 使わない書き方
    - `latest`
    - `^1.2.3`、`~1.2.3`、`>=1.2.3`
    - `@v4` のようなタグだけの指定
