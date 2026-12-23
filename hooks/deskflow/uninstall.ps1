if (-not (Test-AdminElevationOrWarn 'deskflow 卸载 MSI 需要管理员权限，已跳过 msiexec /x。')) { return }

# x64 / arm64 ProductCode（ExeAtlas / MSI Property）
$codes = @(
    '{9E3B2247-66B4-47B2-8C65-986CC86ADEA6}'
    '{C281A69C-6199-4478-B22A-F3A2EE6796D2}'
)
foreach ($code in $codes) {
    $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/x', $code, '/qn', '/norestart') -Wait -PassThru
    if ($p.ExitCode -in 0, 1605, 3010) {
        # 0 ok, 1605 not installed, 3010 reboot required
        if ($p.ExitCode -eq 0) { info "[deskflow] msiexec /x $code ok" }
    } else {
        Write-Warning "[deskflow] msiexec /x $code exit=$($p.ExitCode)"
    }
}

[void](Remove-ScoopService -ServiceName 'Deskflow' -ProcessNames @('deskflow', 'deskflow-core', 'deskflow-daemon') -Log)
