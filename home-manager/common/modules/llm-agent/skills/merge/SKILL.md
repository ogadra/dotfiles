---
name: merge
description: 別のブランチを今のブランチへマージし、コンフリクトを両方の側の意図が残るように解く。ブランチを取り込むとき、マージでコンフリクトが起きたとき、またはユーザーが「マージして」「取り込んで」「コンフリクトを解いて」と言ったときに使う。Merges a branch and resolves conflicts by keeping the intent of both sides.
allowed-tools: Bash(git checkout:*), Bash(git switch:*), Bash(git merge:*), Bash(git merge-base:*), Bash(git add:*), Bash(git commit:*), Bash(git status:*), Bash(git branch:*), Bash(git fetch:*), Bash(git diff:*), Bash(git log:*), Bash(git grep:*), Bash(gh pr list:*)
---

# Merge

取り込み元のブランチを取り込み先のブランチへマージする。

## 手順

### 1. マージする

```bash
git fetch origin
git checkout <取り込み先>
git merge origin/<取り込み元> --no-edit
```

マージがブロックされたら、別の手段を探さずにユーザーへ報告する。

### 2. コンフリクトに対処する

コンフリクトしたファイルごとに次の順で解く。

1. 両方の側がファイルに加えた変更をmerge-baseからの差分で確かめる
    ```bash
    mb=$(git merge-base HEAD MERGE_HEAD)
    git diff $mb HEAD -- <file>
    git diff $mb MERGE_HEAD -- <file>
    ```
2. 両方の側がそのファイルを変えた意図を確かめる
    ```bash
    git log --format='%h %s' $mb..HEAD -- <file>
    git log --format='%h %s' $mb..MERGE_HEAD -- <file>
    gh pr list --state all --search '<commit hash>' --json number,title,body
    ```
    - コミットのメッセージと、コミットを含むPRのtitleとbodyから、各側が何のために変えたかを書き出す
    - 片方が消したもの、名前を変えたものを書き出す
        - クラス
        - 関数
        - 定数
        - テストデータ
3. 両方の意図が両立するかを判断する
    - 両立する場合
        - コンフリクトしたhunkを、両方の意図を満たすように書き直す
        - 片方のhunkをそのまま採らない
    - 両立しない場合
        - 同じ振る舞いを両方の側が別の結果に変えている場合を指す
        - 書き直さずにAskUserQuestionで聞く
        - `question` に両方の意図と差分を書く
4. 書き直したファイルに、手順1の両方の差分と手順2の両方の意図が残っていることを確かめる
    - 手順2で書き出した、消えたものや名前が変わったものを参照する箇所が残っていない
        ```bash
        git grep -n '<消えた名前>'
        ```
5. 書き直したファイルを `git add` する

#### `--ours` と `--theirs` を使える条件

`git checkout --ours` と `--theirs` は、次の両方を確かめた場合に限り使える。

- 両方の差分がコンフリクトしたhunkの中だけにあると手順1で確かめた
- 採る側のバージョンがもう片方の意図も満たしていると手順3で確かめた

この2つはファイル全体を片方のバージョンにするので、そのファイルで自動マージしたもう片方の変更も消す。

#### 生成されるファイル

lockファイルのように別のファイルから生成されるファイルは、どちらのバージョンも採らずに作り直す。

1. 取り込み元のバージョンに、取り込み先がmerge-baseから加えた差分を当てる
2. 作り直したファイルが生成元のファイルと整合することを検証する

### 3. コンフリクトしなかったファイルを確かめる

自動でマージされたファイルも、次のことを確かめる。

- 生成されるファイル
    - 生成元のファイルと整合している
- 片方が変えた前提
    - もう片方の変更のうち、その前提に依存する箇所が新しい前提に合っている
    - 手順2の2で書き出した、消えたものや名前が変わったものを参照する箇所が残っていない
- テスト
    - もう片方の側が足したテストのモックと期待値が、マージ後のテストデータと実装に合っている

### 4. マージを完了する

1. `git commit --no-edit` でマージを完了する
2. 両方の親との差分が、それぞれもう片方の側の変更だけになっていることを確かめる
    ```bash
    git diff HEAD^1 HEAD --stat
    git diff HEAD^2 HEAD --stat
    ```
