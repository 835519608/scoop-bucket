# Resolve Scoop current Junction, then start WorkBuddy.exe from the real path.
$ErrorActionPreference = 'Stop'
Remove-Item Env:ELECTRON_RUN_AS_NODE -ErrorAction SilentlyContinue

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$item = Get-Item -LiteralPath $here -Force
if ($item.LinkType -and $item.Target) {
    $t = $item.Target
    if ($t -is [Array]) { $t = $t[0] }
    $here = [string]$t
}

$exe = Join-Path $here 'WorkBuddy.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    throw "WorkBuddy.exe missing: $exe"
}

Start-Process -FilePath $exe -WorkingDirectory $here
