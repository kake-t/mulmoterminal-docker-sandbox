$ErrorActionPreference = 'Stop'
$project = (Get-Location -PSProvider FileSystem).Path
$sandboxName = Split-Path -Leaf $project
if (!$sandboxName -or $sandboxName.StartsWith('-')) { throw "Invalid sandbox name: $sandboxName" }

function Invoke-SandboxCommand {
    & sbx @args
    if ($LASTEXITCODE -ne 0) { throw "sbx $($args[0]) failed ($LASTEXITCODE)" }
}

function Get-ProjectSandbox {
    $items = (Invoke-SandboxCommand ls --json | Out-String) | ConvertFrom-Json
    foreach ($item in $items) {
        if ($item.name -eq $sandboxName) {
            if ($item.workspaces[0] -ne $project) {
                throw "Sandbox '$sandboxName' belongs to another workspace. Check sbx ls --json."
            }
            return $item
        }
    }
}
