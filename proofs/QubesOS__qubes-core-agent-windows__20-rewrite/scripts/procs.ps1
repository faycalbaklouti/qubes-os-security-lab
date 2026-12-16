param([string]$kill = "")
# Lists the processes a test may have started and the marker files of the test payloads; "kill" ends them afterwards.
# The cmd.exe that runs this script for the test runner is left out.
$runner = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID").ParentProcessId
$names = 'CalculatorApp.exe', 'calc.exe', 'msedge.exe', 'notepad.exe', 'cmd.exe', 'WindowsTerminal.exe', 'soffice.exe', 'soffice.bin', 'swriter.exe', 'mspaint.exe', 'wscript.exe'
$procs = Get-CimInstance Win32_Process | Where-Object { $names -contains $_.Name -and $_.ProcessId -ne $runner } | Sort-Object CreationDate
foreach ($p in $procs) {
    $title = (Get-Process -Id $p.ProcessId -ErrorAction SilentlyContinue).MainWindowTitle
    '{0,-19} pid={1,-6} started={2:HH:mm:ss} title=''{3}'' cmdline={4}' -f $p.Name, $p.ProcessId, $p.CreationDate, $title, $p.CommandLine
}
Get-ChildItem C:\Users\Public\rcaw-*.txt -ErrorAction SilentlyContinue | ForEach-Object { 'marker ' + $_.Name + ': ' + (Get-Content $_.FullName -Raw).Trim() }
if ($kill) {
    $procs | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Remove-Item C:\Users\Public\rcaw-*.txt -ErrorAction SilentlyContinue
    'killed test processes and removed markers'
}
