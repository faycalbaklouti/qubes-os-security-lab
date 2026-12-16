param([string]$v = "stock", [string]$files = "")
# Runs as SYSTEM (scheduled task). Installs C:\l7\build\<v>\<file> over the stock QWT 4.3.0 files, or restores stock.
# A file that is in use (windows-utils.dll is loaded by other Qubes services) is renamed to <name>.l7old-<ticks>
# first, then the new copy is written; every installed file is checked against its source hash.
$log = "C:\l7\swap.log"
$bin = "C:\Program Files\Qubes Tools\bin"
$rpc = "C:\Program Files\Qubes Tools\qubes-rpc-services"
$dest = @{ "windows-utils.dll" = "C:\Windows\System32"; "qrexec-agent.exe" = $bin; "gui-agent.exe" = $bin; "open-url.exe" = $rpc; "vm-file-editor.exe" = $rpc }
$all = "windows-utils.dll", "qrexec-agent.exe", "gui-agent.exe", "open-url.exe", "vm-file-editor.exe"
New-Item -ItemType Directory -Force C:\l7\stock | Out-Null
foreach ($f in $all) {
  if (-not (Test-Path "C:\l7\stock\$f")) { Copy-Item (Join-Path $dest[$f] $f) "C:\l7\stock\$f" }
  Get-ChildItem (Join-Path $dest[$f] "$f.l7old-*") -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
}
"=== swap to '$v' files='$files' at $(Get-Date -Format o)" | Add-Content $log
Stop-Service QubesGuiWatchdog -Force -ErrorAction SilentlyContinue
Get-Process gui-agent -ErrorAction SilentlyContinue | Stop-Process -Force
Stop-Service QrexecAgent -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$list = $all
if ($v -ne "stock") { $list = $files.Substring(1).Split(",") }
foreach ($f in $list) {
  $src = "C:\l7\stock\$f"
  if ($v -ne "stock") { $src = "C:\l7\build\$v\$f" }
  $d = Join-Path $dest[$f] $f
  $want = (Get-FileHash $src).Hash
  if ((Test-Path $d) -and (Get-FileHash $d).Hash -eq $want) { "$f already matches $v" | Add-Content $log; continue }
  try { Copy-Item $src $d -Force -ErrorAction Stop }
  catch {
    "$f in use, renaming: $($_.Exception.Message)" | Add-Content $log
    Move-Item $d "$d.l7old-$((Get-Date).Ticks)" -Force
    Copy-Item $src $d -Force
  }
  if ((Get-FileHash $d).Hash -ne $want) { "ERROR $f does not match $src" | Add-Content $log }
}
foreach ($f in $all) {
  "{0,-20} {1}" -f $f, (Get-FileHash (Join-Path $dest[$f] $f)).Hash.ToLower() | Add-Content $log
}
Start-Service QrexecAgent
Start-Service QubesGuiWatchdog
"services: " + ((Get-Service QrexecAgent, QubesGuiWatchdog | ForEach-Object { $_.Name + "=" + $_.Status }) -join " ") | Add-Content $log
