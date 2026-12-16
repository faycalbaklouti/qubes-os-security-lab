# Runs as SYSTEM: puts the gui-agent.exe of a variant (C:\rv3gaw2\<variant>\, or the saved stock copy) in place.
param([string]$v = "stock")
$dst = "C:\Program Files\Qubes Tools\bin\gui-agent.exe"
New-Item -ItemType Directory -Force C:\rv3gaw2\stock | Out-Null
if (-not (Test-Path C:\rv3gaw2\stock\gui-agent.exe)) { Copy-Item $dst C:\rv3gaw2\stock\gui-agent.exe }
$src = "C:\rv3gaw2\$v\gui-agent.exe"
Stop-Service QubesGuiWatchdog -Force -ErrorAction SilentlyContinue
Get-Process gui-agent -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 3
Get-ChildItem "$dst.rv3old-*" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
try { Copy-Item $src $dst -Force -ErrorAction Stop } catch { Move-Item $dst "$dst.rv3old-$((Get-Date).Ticks)" -Force; Copy-Item $src $dst -Force }
"installed $v gui-agent.exe sha256 " + (Get-FileHash $dst).Hash.ToLower()
"SWAP_DONE $v"
