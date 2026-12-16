# gui-agent logs written in the last $min minutes: starts, key handling, warnings, errors, crashes
param([int]$min = 5)
Get-ChildItem "C:\Program Files\Qubes Tools\log\gui-agent-*.log", "Q:\Qubes Logs\gui-agent-*.log" -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-$min) } | Sort-Object LastWriteTime | ForEach-Object {
  "== " + $_.Name
  Get-Content $_.FullName | Select-String -Pattern "Log started|Module version|ErrUEF|keycode|-E\]" | ForEach-Object { $_.Line }
}
"gui-agent processes: " + ((Get-Process gui-agent -ErrorAction SilentlyContinue | ForEach-Object { "pid=" + $_.Id + " started=" + $_.StartTime.ToString("HH:mm:ss") }) -join ", ")
