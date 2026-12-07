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

## 常駐アプリの自動起動

メニューバーやバックグラウンドで動き続けるアプリを入れるときは、ログイン時に起動するよう設定する。

- アプリにログイン時に起動する設定があるとき
    - その設定を有効にし、ログイン項目の登録はアプリに任せる
    - 例: `home-manager/common/apps/asyar` の `settings.general.startAtLogin`
- その設定がないとき
    - `launchd.agents` で起動する
- アプリ自身の登録と `launchd.agents` を両方使わない
    - アプリが2回起動する

## Nixスクリプト

- `echo` を書いてよい場面
    - 別のコマンドへのパイプ
    - ファイル末尾への改行の追加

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
