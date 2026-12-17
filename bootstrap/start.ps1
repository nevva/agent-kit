# Agent Kit. Generated from bootstrap/ and template/ by build.py.
[CmdletBinding()]
param([string]$Name = 'my-app')
$ErrorActionPreference = 'Stop'
if ($Name -cnotmatch '^[a-z][a-z0-9-]{0,47}$' -or $Name.EndsWith('-') -or
    $Name -match '^(con|prn|aux|nul|com[1-9]|lpt[1-9])$') {
    throw 'Use 1-48 lowercase ASCII letters, digits or internal hyphens. Start with a letter and avoid Windows device names.'
}
if ((Get-Location).Provider.Name -ne 'FileSystem') { throw 'Open a local folder first.' }
$Folder = Join-Path (Get-Location).ProviderPath $Name
if ($Folder.Contains(',') -or $Folder.StartsWith('\\')) { throw 'Choose a local path without commas.' }
if (Test-Path -LiteralPath $Folder) { throw "$Folder exists. Choose a new name or reopen it in VS Code." }
if (!(Get-Command docker -CommandType Application -ErrorAction SilentlyContinue)) {
    throw 'Add docker to PATH. For Rancher Desktop use dockerd (moby).'
}
$Engine = & docker info --format '{{.OSType}}'
if ($LASTEXITCODE -ne 0 -or $Engine -ne 'linux') {
    throw 'Start Docker Desktop (Linux containers) or Rancher Desktop (moby). Check docker context ls.'
}
$Code = Get-Command code -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
if (!$Code) {
    $Code = @("$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin\code.cmd", "$env:ProgramFiles\Microsoft VS Code\bin\code.cmd") |
        Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (!$Code) { throw 'Add VS Code (code.cmd) to PATH and restart PowerShell.' }
& $Code --install-extension ms-vscode-remote.remote-containers
if ($LASTEXITCODE -ne 0) { throw 'VS Code could not install Dev Containers.' }
$null = New-Item -ItemType Directory -Path $Folder
# TEMPLATE
$HexPath = [BitConverter]::ToString([Text.Encoding]::UTF8.GetBytes($Folder)).Replace('-', '').ToLowerInvariant()
Write-Host "Opening $Folder. Review the workspace and the automatic task in VS Code before approving them."
Write-Host 'If the menu does not open, run bash kit start in the container terminal.'
& $Code --new-window --folder-uri "vscode-remote://dev-container+$HexPath/workspaces/$Name"
if ($LASTEXITCODE -ne 0) { throw 'Open the project folder in VS Code and run Dev Containers: Reopen in Container.' }
