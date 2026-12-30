# ProgramData\MetaQuotes 与 AppData\MetaQuotes 由 MT4/MT5 共用 → persist\metatrader-shared，避免两应用各指一处。
$persistMappings = @(
    @{
        Label         = 'programdata'
        Source        = 'ProgramData/MetaQuotes'
        Target        = '$scoopdir\persist\metatrader-shared\ProgramData'
        EnsureTarget  = $true
    }
    @{
        Label         = 'roaming'
        Source        = 'AppData/MetaQuotes'
        Target        = '$scoopdir\persist\metatrader-shared\AppData'
        EnsureTarget  = $true
    }
)

$stopProcessNames = @('terminal64', 'metaeditor64', 'metatester64', 'terminal', 'metaeditor')
$vendorShortcutExtraNames = @('MetaTrader 5', 'MetaEditor 5')
