# wclean.ps1: undo the Whonix installer run (VMs, VirtualBox, Whonix-Starter, unpack dir, markers)
$vbm = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
if (Test-Path $vbm) { foreach ($vm in "Whonix-Gateway-LXQt", "Whonix-Workstation-LXQt") { & $vbm unregistervm $vm --delete 2>&1 | Out-Null } }
Get-Process VirtualBox*, VBox* -ErrorAction SilentlyContinue | Stop-Process -Force
$apps = Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*, HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* -ErrorAction SilentlyContinue |
  Where-Object { $_.DisplayName -match 'VirtualBox|Whonix' -and $_.PSChildName -match '^\{' }
foreach ($a in $apps) { "uninstalling " + $a.DisplayName; Start-Process msiexec.exe -ArgumentList "/x $($a.PSChildName) /qn /norestart" -Wait }
Remove-Item -Recurse -Force "$env:LOCALAPPDATA\WhonixInstaller-*", "$env:USERPROFILE\VirtualBox VMs" -ErrorAction SilentlyContinue
Remove-Item -Force C:\Users\Public\l7b-planted-ran.txt -ErrorAction SilentlyContinue
"VBoxManage present: " + (Test-Path $vbm)
"WhonixStarter present: " + (Test-Path "C:\Program Files\WhonixStarter\WhonixStarter.exe")
