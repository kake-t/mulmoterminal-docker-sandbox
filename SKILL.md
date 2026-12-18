---
name: mulmoterminal-docker-sandbox
description: >
  Windows の Docker Sandboxes（sbx）で最新版の MulmoTerminal、uv、Codex、
  Claude Code が使えるプロジェクト別の開発環境を起動、接続、停止する。
---

# MulmoTerminal Docker Sandbox

PowerShell の現在位置を対象プロジェクトのルートに保つ。
スキルが別の場所にある場合は、以下の `.\scripts` をこの SKILL.md に隣接する
`scripts` の絶対パスに置き換え、呼び出し演算子 `&` で実行する。
プロジェクトは書き込み可能な状態で共有される。

`run_sbx.ps1` は新規作成時も再利用時も、Sandbox 内の Git のグローバル設定で
`core.pager` が未設定なら `cat` を設定する。これで `pager` がない環境でも
`git branch` などの出力を直接表示できる。
`git fetch` で GitHub のユーザー名を求められる場合は、接続先と Sandbox 内の Git 認証設定を確認する。

## ワークツリー

MulmoTerminal で作成した Git ワークツリーは VS Code と同じ兄弟ディレクトリ
`../<リポジトリ名>.worktrees/<タスク名>/` に保存される。
起動時にプロジェクトと兄弟ディレクトリを個別に書き込み可能な状態で共有し、
対象リポジトリの管理用ディレクトリを兄弟ディレクトリにリンクする。
追加マウントがない旧 Sandbox は作業を保存してから再作成する。
Windows 側にもファイルは残るが、Git の操作は Sandbox 内で行う。
以前の保存先に作業が残っている場合は自動移行しない。
既存の作業を確認し、必要な変更を保存してから移行する。

## 起動

Docker Sandboxes にログインし、ローカルの v3 kit ビルドが使えることを確認する。
初回は [kit/kit.dockerfile](kit/kit.dockerfile) を sbx がビルドする。
ビルドと起動時の最新版確認にはネットワーク接続が必要。

```powershell
# 自動操作では対話入力を待たずに起動する
.\scripts\run_sbx.ps1 -Detach

# Claude Code（既定）
.\scripts\run_sbx.ps1

# Codex
.\scripts\run_sbx.ps1 -Agent codex
```

Sandbox 名には現在のフォルダ名を使う。
新規作成時も再利用時も `-Agent` を省略すると Claude Code で開く。
作成時と異なるエージェントを使う場合は同じ環境でその CLI を起動する。
認証は各 CLI の案内に従う。-Detach は対話用 CLI を開かない。

起動成功後に [MulmoTerminal](http://127.0.0.1:54567/) を案内する。
ホストのポート 54567 は一度に一つのプロジェクトだけが利用できる。

新規作成に成功したら、次の案内もユーザーに表示する。`<Sandbox名>` は
作成したプロジェクトの実際の Sandbox 名に置き換える。コマンドは自動実行しない。

GitHub に接続する場合は、Windows 側の PowerShell で次のコマンドを実行してください。

```powershell
sbx secret set github --sandbox '<Sandbox名>'
```

## 別ターミナルからの接続と停止

同じプロジェクトで実行する。停止すると実行中のセッションも終了する。

```powershell
.\scripts\attach_sbx.ps1
# 作業終了後
.\scripts\stop_sbx.ps1
```

同名の別プロジェクトやポートの競合は `sbx ls --json` と `sbx inspect <名前>` で調べる。
既存環境を自動削除しない。起動ログは Sandbox 内の
`~/.local/state/mulmo-sbx/server.log` にある。
稼働中に新版が出た場合は作業を保存して停止し、再度起動する。
