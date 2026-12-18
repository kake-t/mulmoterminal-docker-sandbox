param(
    [ValidateSet('codex','claude')][string]$Agent = 'claude',
    [switch]$Detach
)
. "$PSScriptRoot/common.ps1"
$item = Get-ProjectSandbox
$Agent = $Agent.ToLowerInvariant()
if (!$item) {
    $kit = (Resolve-Path "$PSScriptRoot/../kit").Path
    Invoke-SandboxCommand run -d --name $sandboxName --publish 127.0.0.1:54567:54567 --kit $kit $Agent $project
    $item = Get-ProjectSandbox
} elseif ($item.status -ne 'running') {
    Invoke-SandboxCommand run -d --name $sandboxName
}
if (!$item -or !$item.effective_working_dir) { throw 'Cannot determine sandbox workspace.' }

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
