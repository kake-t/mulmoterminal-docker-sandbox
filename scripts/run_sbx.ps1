param(
    [ValidateSet('codex','claude')][string]$Agent = 'claude',
    [switch]$Detach
)
. "$PSScriptRoot/common.ps1"
$item = Get-ProjectSandbox
$worktrees = "$project.worktrees"
function Assert-WorktreeMount($sandbox) {
    $expected = "${worktrees}:$($sandbox.effective_working_dir).worktrees"
    if ($sandbox.mounts -notcontains $expected) {
        throw "Missing writable mount $expected. Save your work and recreate sandbox '$sandboxName'."
    }
}
if ($item) { Assert-WorktreeMount $item }
$directory = [IO.Directory]::CreateDirectory($worktrees)
if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) {
    throw "Unexpected link: $worktrees"
}
$Agent = $Agent.ToLowerInvariant()
if (!$item) {
    $kit = (Resolve-Path "$PSScriptRoot/../kit").Path
    Invoke-SandboxCommand run -d --name $sandboxName --publish 127.0.0.1:54567:54567 --kit $kit $Agent $project $worktrees
    $item = Get-ProjectSandbox
} elseif ($item.status -ne 'running') {
    Invoke-SandboxCommand run -d --name $sandboxName
}
if (!$item -or !$item.effective_working_dir) { throw 'Cannot determine sandbox workspace.' }
Assert-WorktreeMount $item

$script = [IO.File]::ReadAllText("$PSScriptRoot/start-mulmoterminal.sh").Replace("`r","")
$encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($script))
Invoke-SandboxCommand exec -w $item.effective_working_dir $sandboxName bash -c "echo $encoded | base64 -d | bash"
$url = 'http://127.0.0.1:54567/'
Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 10 | Out-Null
Write-Host "MulmoTerminal $url"
if (!$Detach) {
    if ($item.agent -eq $Agent) {
        Invoke-SandboxCommand run --name $sandboxName
    } else {
        Invoke-SandboxCommand exec -it -w $item.effective_working_dir $sandboxName $Agent
    }
}
