# Runs as SYSTEM: the boot-time qubes.NotifyTools request in the newest qrexec-agent log, and the state of the Qubes services.
$log = Get-ChildItem "Q:\Qubes Logs\qrexec-agent-*.log" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1
"   log file: " + $log.Name
Get-Content $log.FullName | Select-String -Pattern "qubes.NotifyTools" | Select-Object -First 2 | ForEach-Object { "   " + $_.Line }
Get-Service QrexecAgent, QubesGuiWatchdog | ForEach-Object { "   service " + $_.Name + "=" + $_.Status }
