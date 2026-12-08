# CLAUDE.md

## 概要

Nix Flakes + Home Managerで管理するdotfiles。これらのマシンで使うツールやアプリの設定は、このリポジトリに置く。

### マシンプロファイル

| ホスト名 | アーキテクチャ | OS | デスクトップ環境 |
|---|---|---|---|
| `bisharp` | x86_64-linux | NixOS | KDE Plasma 6 |
| `xurkitree` | x86_64-linux | NixOS | KDE Plasma 6 |
| `stakataka` | aarch64-darwin | macOS | - |
| `wormadam` | aarch64-darwin | macOS | - |

## 検証

- ビルド
    - AIは `make build` と `nix build` を実行しない
    - PRを出し、CI(`.github/workflows/build.yml`)の結果を `gh pr checks` で確かめる
- flakeが参照するスクリプト
    - `nix eval` の前に `git add` でgitに載せる

## 依存の更新

- nixpkgsのrevは、コミット日から3日以上経ったものを採用する
- `merge-freeze`
    - `.github/workflows/merge-freeze.yml` が各PRに付けるstatus
    - Renovateのブランチ(`renovate/*`)では、PRを作ってから3日間 `pending` になり、その後 `success` になる
    - それ以外のブランチでは、最初から `success` になる
- `merge-freeze` が `success` になっていないPRはマージしない

## ファイルの置き場所

| 対象 | 置き場所 |
|---|---|
| マシンのシステム設定 | `profiles/<hostname>/` |
| マシンのHome Manager設定 | `home-manager/profiles/<hostname>/` |
| 新しいCLIツール | `home-manager/common/cli/<toolname>/default.nix` |
| 新しいGUIアプリ | `home-manager/common/apps/<category>/<appname>/` |
| Linux固有の設定 | `home-manager/nixos/` |

## Nixスクリプト

- `echo` を書いてよい場面
    - 別のコマンドへのパイプ
    - ファイル末尾への改行の追加

## シェルスクリプト

- 実行ビットを付けない
    - `bash <path>` の形で実行する
    - hookのcommandや、スクリプトから別のスクリプトを呼ぶ場所も同じ
- `.github/scripts/check_exec_bit.sh` が、実行ビットの付いたファイルを検出する
    - hkのpre-commitとCIのLintのworkflowの両方が実行する

## コードスタイル

- 既存のコードに足すとき
    - 周りと同じ書き方にする
- スタイルを変えるとき
    - 既にあるコードも新しいスタイルに書き直す

## コメント

- 英語で書く
- 1行に収める
- 次のものを書く
    - その値を選んだ理由
    - 設定プロパティの効果
    - 取りうる値
    - 単位
    - 範囲
    - バージョンによる注意点
