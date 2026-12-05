# Runs from manifest installer.script (before link_current / shortcuts).
foreach ($name in @('WorkBuddy-Launch.vbs', 'WorkBuddy-Launch.ps1')) {
    $src = Join-Path $PSScriptRoot $name
    if (-not (Test-Path -LiteralPath $src)) {
        throw "workbuddy-cn: launcher template missing: $src"
    }
    Copy-Item -LiteralPath $src -Destination (Join-Path $dir $name) -Force
}
Remove-Item -LiteralPath (Join-Path $dir 'WorkBuddy-Launch.cmd') -Force -ErrorAction SilentlyContinue
