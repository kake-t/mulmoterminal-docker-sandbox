# MulmoTerminal Docker Sandbox

Windows の PowerShell から、プロジェクトごとに Docker Sandboxes（`sbx`）で MulmoTerminal を起動するスキルです。Sandbox 内で Claude Code、Codex、uv を使えます。

## 準備

- Docker Sandboxes にログインし、ローカルの v3 kit をビルドできる状態にします。
- 初回ビルドと起動時のバージョン確認にはネットワーク接続が必要です。
- kit のビルド時に kernel.org から Git の最新安定版を取得し、SHA-256 を照合してインストールします。既存の Sandbox やビルド済みイメージを再利用する場合、Git は更新されません。
- このリポジトリは `kit` と `scripts` の配置を保ったまま保存してください。

## 起動

PowerShell で**作業対象のプロジェクトのルート**に移動します。以下のパスは手元の配置に合わせて変更してください。

```powershell
$scripts = 'C:\tools\mulmoterminal-docker-sandbox\scripts'
Set-Location 'C:\workspace\my-app'
& "$scripts\run_sbx.ps1" -Detach
```

起動に成功したら、ブラウザーで [MulmoTerminal](http://127.0.0.1:54567/) を開きます。`-Detach` を指定すると、対話用 CLI を開かずに PowerShell に戻ります。

**プロジェクトは書き込み可能な状態で共有されます。** Sandbox 内でのファイル変更は Windows 側にも反映されます。

## CLI とシェルを使う

同じプロジェクトで再度起動すると、既存の Sandbox を再利用します。目的に合わせて次のいずれかを実行してください。

| 操作 | PowerShell コマンド |
| --- | --- |
| Claude Code を開く（既定） | `& "$scripts\run_sbx.ps1"` |
| Codex を開く | `& "$scripts\run_sbx.ps1" -Agent codex` |
| 起動中の Sandbox で Bash を開く | `& "$scripts\attach_sbx.ps1"` |

別の PowerShell から接続するときも、最初に `$scripts` を設定し、同じプロジェクトのルートに移動してください。

各 CLI の認証は画面の案内に従います。GitHub に接続する場合は、Windows 側で次のコマンドを実行します。`my-app` は実際の Sandbox 名に置き換えてください。

```powershell
sbx secret set github --sandbox 'my-app'
```

MulmoTerminal で作成した Git ワークツリーは VS Code と同じ兄弟ディレクトリに保存されます。例えば `C:\workspace\my-app` のタスク `fix-login` は `C:\workspace\my-app.worktrees\fix-login` に作成されます。起動時に格納先を用意し、プロジェクトと格納先を個別に書き込み可能な状態で共有します。既存の格納先も共有対象です。

旧構成の Sandbox は追加マウントがないため再作成が必要です。Sandbox 内の作業を保存してから再作成してください。旧 `.worktrees` の内容は自動移動しません。Git の管理情報には環境固有の絶対パスが含まれる場合があるため、Git 操作は作成した環境で行ってください。

## 停止と再起動

停止すると実行中のセッションも終了します。作業を保存してから、対象プロジェクトのルートで実行してください。

```powershell
& "$scripts\stop_sbx.ps1"
```

Sandbox は削除されません。再開するときや MulmoTerminal の新版を反映するときは、もう一度 `run_sbx.ps1` を実行します。

## 起動できないとき

- **名前の競合** — Sandbox 名はプロジェクトのフォルダー名です。`sbx ls --json` と `sbx inspect my-app` で同名の別プロジェクトがないか確認してください。
- **ポートの競合** — ホストのポート `54567` は同時に 1 プロジェクトだけが使えます。先に起動したプロジェクトのルートで停止してから切り替えてください。
- **サーバーの起動エラー** — Sandbox 内の `~/.local/state/mulmo-sbx/server.log` を確認してください。

エージェント向けの実行手順は [SKILL.md](SKILL.md) にあります。
