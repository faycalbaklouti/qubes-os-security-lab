param([string]$v = "stock", [string]$files = "")
$arg = "-NoProfile -ExecutionPolicy Bypass -File C:\l7\swap.ps1 -v $v -files x$files"
$act = New-ScheduledTaskAction -Execute "powershell.exe" -Argument $arg
Register-ScheduledTask -TaskName e2el7swap -Action $act -User "SYSTEM" -RunLevel Highest -Force | Out-Null
Start-ScheduledTask -TaskName e2el7swap
"scheduled swap to $v ($files)"
