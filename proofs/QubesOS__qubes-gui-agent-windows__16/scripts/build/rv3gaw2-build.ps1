# EWDK Release builds of qubes-gui-agent-windows for this run, with qubes-builderv2's local build script.
# Usage: rv3gaw2-build.ps1 <master|pr16>. Uses its own artifacts copy (C:\rv3gaw2\artifacts); C:\rc is left as it is.
param([string]$Name)
$ErrorActionPreference = "Continue"
$env:MSBUILDDISABLENODEREUSE = "1"
Import-Module powershell-yaml
$builder = "C:\rc\qwt\builderv2\qubesbuilder\plugins\build_windows\scripts\local\build.ps1"
$art = "C:\rv3gaw2\artifacts-$Name"
if (Test-Path $art) { Remove-Item -Recurse -Force $art }
Copy-Item -Recurse C:\rc\qwt\artifacts $art
New-Item -ItemType Directory -Force C:\rv3gaw2\logs, C:\rv3gaw2\out | Out-Null
Stop-Process -Name MSBuild, cl, link -Force -ErrorAction SilentlyContinue
$log = "C:\rv3gaw2\logs\$Name-Release.log"
$t0 = Get-Date
& powershell.exe -ExecutionPolicy Bypass -File $builder "C:\rv3gaw2\src\$Name\gui-agent-windows" $art Release *> $log
$rc = $LASTEXITCODE
$w = (Select-String -Path $log -Pattern ': warning [A-Z]+[0-9]+' | Measure-Object).Count
$e = (Select-String -Path $log -Pattern ': error [A-Z]+[0-9]+' | Measure-Object).Count
"BUILD $Name cfg=Release rc=$rc warnings=$w errors=$e seconds=$([int]((Get-Date) - $t0).TotalSeconds)"
Select-String -Path $log -Pattern ': (warning|error) [A-Z]+[0-9]+' | Select-Object -First 20 | ForEach-Object { "  " + $_.Line.Trim() }
Select-String -Path $log -Pattern 'Build succeeded|Build FAILED' | Select-Object -First 3 | ForEach-Object { "  " + $_.Line.Trim() }
$o = "C:\rv3gaw2\out\$Name"
if (Test-Path $o) { Remove-Item -Recurse -Force $o }
New-Item -ItemType Directory -Force $o | Out-Null
$bin = Get-ChildItem -Recurse "C:\rv3gaw2\src\$Name\gui-agent-windows\vs2022\x64\Release" -Filter gui-agent.exe | Select-Object -First 1
if ($bin) { Copy-Item $bin.FullName $o -Force } else { "MISSING gui-agent.exe" }
Get-ChildItem "$o\*.exe" | ForEach-Object { "SHA256 $Name {0} {1} ver={2}" -f $_.Name, (Get-FileHash $_.FullName).Hash.ToLower(), $_.VersionInfo.FileVersion }
"RV3GAW2_BUILD_DONE $Name"
