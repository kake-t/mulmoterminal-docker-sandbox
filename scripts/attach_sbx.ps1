. "$PSScriptRoot/common.ps1"
if (!(Get-ProjectSandbox)) { throw "Run run_sbx.ps1 first." }
Invoke-SandboxCommand exec -it $sandboxName bash
