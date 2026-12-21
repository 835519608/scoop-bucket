$exe = Join-Path $dir 'WinShun.exe'
[void](Clear-ScoopAppCompatRunAsAdmin -AppDir $dir -Log)
[void](Repair-ScoopScheduledTaskAction -TaskName 'WinShun' -ExecutablePath $exe -Arguments '--background' -Log)
