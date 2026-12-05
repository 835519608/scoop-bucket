' Silent entry: no console. Runs WorkBuddy-Launch.ps1 hidden.
Option Explicit
Dim sh, fso, dir, ps1, cmd
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
ps1 = dir & "\WorkBuddy-Launch.ps1"
If Not fso.FileExists(ps1) Then
  WScript.Echo "WorkBuddy-Launch.ps1 missing: " & ps1
  WScript.Quit 1
End If
cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """"
' 0 = hide window; False = do not wait
sh.Run cmd, 0, False
