---
name: keybind
description: |
  次のときに使う。

  - キーバインドを消す
  - ユーザーがこう言った
      - 「キーバインドを追加して」
      - 「ショートカットを変えたい」
      - 「このキーを押しても動かない」
  - ショートカットを変える
      - wezterm
      - herdr
      - xremap
      - Karabiner
      - KDE
      - macOS
  - `/keybind` と打った

  どのマシンのどのキーボードでも動くキーバインドを選び、ユーザーが同意してから直す。
---

# Keybind

## 原則

- 同じキーバインドで同じ操作ができるようにする
    - どのマシンでも
    - どのキーボードでも
- キーはユーザーの同意を得てから確定する

## 手順

### 1. 候補

- 2〜4個
- すでにある慣習を検討して選ぶ
    - Emacsの標準のキーバインド
    - ほかのツールの設定の慣習
        - 端末
            - kitty
            - Alacritty
        - herdr
            - tmux
- 各案に書くキー
    - Linux
    - macOS
    - 物理的に同じ位置
    - weztermの `keybinds.nix` の対応
        - `mod`
            - Linuxでは `ALT`
            - macOSではCmdキーの `SUPER`
        - `option`
            - Linuxでは `SUPER`
            - macOSではOptionキーの `ALT`
        - `CTRL`
            - 両方
    - キーボードごとの入れ替え
        - Linux
            - `home-manager/profiles/<hostname>/devices/xremap.nix`
        - macOS
            - `home-manager/common/apps/karabiner/default.nix`

### 2. 押せないキー

- bisharpの内蔵キーボードで、CapsLock位置のCtrl + Shift + X

### 3. 衝突

- 端末
    - wezterm
        - `home-manager/common/apps/terminal/wezterm/keybinds.lua`
            - `home-manager/common/apps/terminal/wezterm/default.nix` にある値
                - `@mod@`
                - `@option@`
    - herdr
        - `home-manager/common/cli/herdr/default.nix` の `keys`
            - weztermが先に受け取るキーは、herdrには届かない
- Linux
    - xremap
        - `home-manager/nixos/xremap/default.nix`
            - wezterm以外のアプリに届く
    - KDE
        - `home-manager/nixos/kwin/shortcuts/`
        - 実機の `~/.config/kglobalshortcutsrc`
            - Nixで管理していないアプリの既定値も入る
- macOS
    - システム
        - `darwin/settings/symbolichotkeys.nix`
            - 書いていないidはmacOSの既定値で有効になる
    - Karabiner
        - `home-manager/common/apps/karabiner/default.nix`
            - Emacs風の割り当てはwezterm以外のアプリに届く
    - macSKK
        - 上書き
            - `home-manager/common/apps/macskk/keyBindingSets.plist`
        - 既定値
            - macSKKのソースの `macSKK/KeyBinding.swift`
        - weztermの `macos_forward_to_ime_modifier_mask = 'SHIFT|CTRL'`
            - CtrlかShiftを含むキーはweztermより先にmacSKKに渡る
    - AltTab
        - `home-manager/common/apps/alt-tab/default.nix`
    - Hammerspoon
        - `home-manager/common/apps/hammerspoon/default.nix`

### 4. 選択

- AskUserQuestionで聞く
    - 選択肢ごとに書く
        - Linuxのキー
        - macOSのキー
        - 押せるかの確認結果
        - 衝突の確認結果
