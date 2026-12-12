param([int]$n = 25)
$log = Get-ChildItem "Q:\Qubes Logs\gui-agent-*.log" | Sort-Object LastWriteTime | Select-Object -Last 1
"gui-agent log: " + $log.Name
Get-Content $log.FullName -Tail $n
"gui-agent processes: " + ((Get-Process gui-agent -ErrorAction SilentlyContinue | ForEach-Object { "pid=" + $_.Id + " started=" + $_.StartTime.ToString("HH:mm:ss") }) -join ", ")
