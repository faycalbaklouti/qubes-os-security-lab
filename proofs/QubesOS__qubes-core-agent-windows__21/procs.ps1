param([string]$kill = "")
# list user-visible processes that a test may have started; optionally kill them afterwards
$names = "CalculatorApp", "calc", "win32calc", "msedge", "notepad", "cmd", "fake-editor"
Get-Process -Name $names -ErrorAction SilentlyContinue | Sort-Object StartTime | ForEach-Object { "{0,-14} pid={1,-6} started={2:HH:mm:ss} title='{3}'" -f $_.ProcessName, $_.Id, $_.StartTime, $_.MainWindowTitle }
Get-ChildItem C:\Users\Public\l7-*.txt -ErrorAction SilentlyContinue | ForEach-Object { "marker $($_.Name): " + (Get-Content $_.FullName -Raw).Trim() }
if ($kill) {
    Get-Process -Name "CalculatorApp", "calc", "msedge", "notepad" -ErrorAction SilentlyContinue | Stop-Process -Force
    Remove-Item C:\Users\Public\l7-*.txt -ErrorAction SilentlyContinue
    "killed test processes and removed markers"
}
