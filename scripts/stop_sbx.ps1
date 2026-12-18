. "$PSScriptRoot/common.ps1"
$item = Get-ProjectSandbox
if ($item -and $item.status -ne 'stopped') { Invoke-SandboxCommand stop $sandboxName }
