---
name: app-install
description: 新しいアプリをdotfilesで入れる。ユーザーが「アプリを入れて」「〇〇をインストールして」と言ったとき、`home-manager/common/apps/` にモジュールを足すとき、またはユーザーが `/app-install` と打ったときに使う。Installs a new app through this repository on macOS and NixOS.
user-invocable: true
---

# 新しいアプリを入れる

## 置き場所

- モジュール
    - `home-manager/common/apps/<category>/<appname>/default.nix`
- 読み込み
    - 使うホストの `home-manager/profiles/<hostname>/default.nix` の `imports` に足す
- 新しいファイル
    - 作ったらすぐに `git add -N <file>` でflakesから見えるようにする

## Nixで入れる

アプリは次の順に探し、最初に見つかった方法でNixから入れる。Homebrewは使わない。macOSのGUIアプリは次の節に従う。

1. Home Managerの `programs.<app>` か `services.<app>`
2. nixpkgsのパッケージ
3. `fetchurl` で固定した公式リリース
    - URLとsha256をモジュールに書く
    - 例
        - `home-manager/common/apps/asyar/package.nix`
        - `home-manager/common/apps/asyar/manifest.json`

## macOSのGUIアプリ

GUIアプリは公式の公証済みリリースを `/Applications` にコピーする。nixpkgsのビルドはad-hoc署名なので、再ビルドのたびにcdhashが変わり、アクセシビリティや画面収録などのTCCの許可が外れる。

### 入れ方

- `home.activation` のスクリプトで公式リリースを入れる
    1. DMGかzipをダウンロードする
    2. sha256を確かめる
    3. `/Applications` にコピーする
    4. 入れたバージョンを `${config.xdg.stateHome}/dotfiles/apps/<app>.version` に書く
- 入れ直す条件
    - `<app>.version` のバージョンとモジュールのバージョンが違う
- 入れ直す前
    - 動いているアプリを止める
- 入れ直したあと
    - 止めたアプリを起動し直す
- バージョンを固定する前
    - `spctl -a -vv <App>.app` で公証済みかを確かめる
- 例
    - `home-manager/common/apps/alt-tab`
    - `home-manager/common/apps/raycast`

### 設定

- `targets.darwin.defaults` か、`xdg.configFile` などで設定ファイルを直接書く
- 例
    - `home-manager/common/apps/alt-tab` の `targets.darwin.defaults`

### nixpkgsのビルドから移るとき

- `tccutil reset <Service> <bundle-id>` で古いcdhashに結び付いたTCCの項目を消す
- アプリが自分で登録した古いLaunchAgentが `/nix/store` を指していれば消す

## プラットフォームで分ける

1つのモジュールでmacOSとNixOSの両方を扱う。

- 条件の書き方
    - `pkgs.stdenv.hostPlatform.isLinux` で書く
    - macOSだけの設定は `lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux)` で囲む
    - `isDarwin` は使わない
    - `pkgs` を使ったトップレベルの `if` で分けない。無限再帰になる
- nixpkgsのパッケージと `services.*`
    - `lib.mkIf pkgs.stdenv.hostPlatform.isLinux` でNixOSだけに入れる
    - 例
        - `home-manager/common/apps/asyar`
        - `home-manager/common/apps/espanso`

## NixOSとmacOSで操作をそろえる

- 両方で動くアプリ
    - NixOSとmacOSのホストの `imports` に足す
    - 設定はモジュールに1回だけ書き、両方のプラットフォームに書き出す
    - 例
        - `home-manager/common/apps/espanso` の `configs` と `matches`
- キーバインド
    - `keybind` スキルに従い、両方のプラットフォームでそろえる
- macOSにしかないアプリ
    - NixOSで同じ役割を持つものを `home-manager/nixos/` に入れる
    - 例
        - Karabiner-Elementsの代わりに `home-manager/nixos/xremap`
        - macSKKの代わりに `home-manager/nixos/libskk`

## 常駐アプリの自動起動

メニューバーやバックグラウンドで動き続けるアプリは、macOSとNixOSの両方でログイン時に起動するよう設定する。

- アプリにログイン時に起動する設定があるとき
    - その設定を有効にし、登録はアプリに任せる
    - 例
        - `home-manager/common/apps/asyar` の `settings.general.startAtLogin`
- その設定がないとき
    - macOS
        - `launchd.agents` で起動する
    - NixOS
        - Home Managerに `services.<app>` があるとき
            - `services.<app>` で起動する
        - Home Managerに `services.<app>` がないとき
            - `xdg.configFile."autostart/<app>.desktop"` を置く
            - 例
                - `home-manager/nixos/cliphist`

アプリ自身に登録を任せたアプリには、`launchd.agents` や `autostart` の `.desktop` を足さない。足すとアプリが2回起動し、「すでに起動しています」のダイアログが繰り返し出ることがある。
