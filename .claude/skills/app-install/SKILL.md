---
name: app-install
description: macOSとNixOSにアプリを入れるときに使う。Installs an app on macOS and NixOS.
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

アプリはmacOSでもNixOSでも次の順に探し、最初に見つかった方法でNixから入れる。

1. Home Managerの `programs.<app>`
2. Home Managerの `services.<app>`
3. nixpkgsのパッケージ
4. `fetchurl` で固定した公式リリース
    - URLとsha256をモジュールに書く

## macOSのGUIアプリ

### 入れ方

- nixpkgsにあるとき
    - `home.activation` のスクリプトでパッケージの `Applications/<App>.app` を `/Applications` にコピーする
- nixpkgsにないとき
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

### 設定

- defaultsで読む設定
    - `targets.darwin.defaults` に書く
- ファイルで読む設定
    - `xdg.configFile` などで設定ファイルを書く

## プラットフォームで分ける

1つのモジュールでmacOSとNixOSの両方を扱う。

- 分岐
    - 属性ごとに `lib.mkIf` で書く
- NixOSだけの設定
    - `lib.mkIf pkgs.stdenv.hostPlatform.isLinux` で囲む
    - GUIアプリの `home.packages` と `services.*` をここに入れる
- macOSだけの設定
    - `lib.mkIf (!pkgs.stdenv.hostPlatform.isLinux)` で囲む
    - GUIアプリは前の節のとおり `/Applications` にコピーする

## NixOSとmacOSで操作をそろえる

- 両方で動くアプリ
    - NixOSとmacOSのホストの `imports` に足す
    - 設定をモジュールに1回だけ書く
    - 書いた設定を両方のプラットフォームに書き出す
- キーバインド
    - `keybind` スキルに従い、両方のプラットフォームでそろえる
- macOSにしかないアプリ
    - NixOSで同じ役割を持つものを `home-manager/nixos/` に入れる

## 常駐アプリの自動起動

メニューバーやバックグラウンドで動き続けるアプリは、macOSとNixOSの両方でログイン時に起動するよう設定する。1つのアプリには次のうち1つの方法だけを使う。

- アプリにログイン時に起動する設定があるとき
    - その設定を有効にし、登録はアプリに任せる
- その設定がないとき
    - macOS
        - `launchd.agents` で起動する
    - NixOS
        - Home Managerに `services.<app>` があるとき
            - `services.<app>` で起動する
        - Home Managerに `services.<app>` がないとき
            - `xdg.configFile."autostart/<app>.desktop"` を置く
