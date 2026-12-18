# Scoop 不主动装 ToDesk_Service；若用户自行装过，尝试清理。
# persist 由 hook.ps1 拆除
[void](Remove-ScoopService -ServiceName 'ToDesk_Service' -ProcessNames @(
        'ToDesk', 'todesk-mcp', 'zagent', 'updater', 'CoreToolsMgrHelper', 'CrashReport'
    ) -Log)
