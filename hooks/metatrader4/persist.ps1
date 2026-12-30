# ProgramData\MetaQuotes 与 AppData\MetaQuotes 由 metatrader5/persist.ps1 统一联接（两应用共用，避免互拆）。
$persistMappings = @()

$stopProcessNames = @('terminal', 'metaeditor', 'terminal64', 'metaeditor64')
$vendorShortcutExtraNames = @('MetaTrader 4', 'MetaEditor')
