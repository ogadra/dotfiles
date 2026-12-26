---
name: pr-create
description: PRを作る、または既存PRのtitleやbodyを直す。ユーザーが「PRを作る」「PR出して」「PRのbodyを直して」「PRのtitleを直して」と言ったとき、ユーザーが `/pr-create` と打ったとき、または `gh pr create` や `gh pr edit --title`、`gh pr edit --body` がhookにブロックされたときに使う。Creates or edits a pull request title and a three-line body.
allowed-tools: Bash(git status:*), Bash(git diff:*), Bash(git log:*), Bash(git rev-parse:*), Bash(git branch:*), Bash(git push:*), Bash(gh pr view:*), Bash(gh pr list:*), Bash(gh repo view:*), Bash(bash ~/.claude/scripts/gh/pr-body.sh:*), Read, Write
---

# PR Create

PRの作成と、titleとbodyの変更は `bash ~/.claude/scripts/gh/pr-body.sh` で実行する。

## PR bodyの条件

やったことを書く。

- 行数
    - 3行以内
    - 空行
        - 数えない
    - 箇条書き
        - 1項目を1行と数える

次は書かない。

- 理由
- 見出し
- 動作確認
- 変更ファイルの列挙
- 定型句
    - `Generated with`

## 作成の手順

### 1. 変更の把握

`git log` と `git diff` でコミット済みの変更を見る。未コミットの変更が残っていればユーザーに確認する。

### 2. push

```bash
git push -u origin <branch>
```

### 3. bodyの作成

`mktemp` で一時ファイルを作り、`mktemp` が返したパスにWriteでbodyを書く。

```bash
mktemp
```

### 4. 作成

```bash
bash ~/.claude/scripts/gh/pr-body.sh --title <title> --body-file <path> --base main
```

スクリプトが終わるまで待つ。

- body
    - `--body-file` でだけ渡せる
- `--draft` などの残りの引数
    - `gh pr create` にそのまま渡す

## 編集の手順

`--edit` を付ける。

```bash
bash ~/.claude/scripts/gh/pr-body.sh --edit [--title <title>] [--body-file <path>] [<PR番号>]
```

- PR番号を省略した場合
    - 現在のブランチのPRを対象にする
- `--title` と `--body-file`
    - 少なくとも一方を渡す
    - 渡さなかったほうは変わらない
- `gh pr edit` を直接実行してよいもの
    - ラベル

## スクリプトが拒否したときの対応

- 行数超過
    - bodyを3行以内に削る
- findings
    - stderrのJSONを読む
        - `problem`
        - `fix`
    - bodyを直す

直したら同じコマンドをそのまま実行する。

- パス数
    - ブランチごとに数える
- 拒否条件
    - `mechanical`
        - 毎回
    - `llm`
        - 1パス目だけ
