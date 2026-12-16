# EWDK builds for test (#19), with qubes-builderv2's local build script.
# Usage: rv3-build.ps1 prep | wu | agent <name> <Release|Debug>
# Uses its own artifacts copy (C:\rv3\artifacts) so the earlier lane's C:\rc tree is left as it is.
param([string]$Step, [string]$Name = "", [string]$Cfg = "Release")
$ErrorActionPreference = "Continue"
$env:MSBUILDDISABLENODEREUSE = "1"
Import-Module powershell-yaml
$builder = "C:\rc\qwt\builderv2\qubesbuilder\plugins\build_windows\scripts\local\build.ps1"
$art = "C:\rv3\artifacts"
New-Item -ItemType Directory -Force C:\rv3\logs, C:\rv3\out | Out-Null

function Build($src, $tag, $cfg) {
    Stop-Process -Name MSBuild, cl, link -Force -ErrorAction SilentlyContinue
    $log = "C:\rv3\logs\$tag.log"
    $t0 = Get-Date
    & powershell.exe -ExecutionPolicy Bypass -File $builder $src $art $cfg *> $log
    $rc = $LASTEXITCODE
    $w = (Select-String -Path $log -Pattern ': warning [A-Z]+[0-9]+' | Measure-Object).Count
    $e = (Select-String -Path $log -Pattern ': error [A-Z]+[0-9]+' | Measure-Object).Count
    "BUILD $tag cfg=$cfg rc=$rc warnings=$w errors=$e seconds=$([int]((Get-Date) - $t0).TotalSeconds)"
    Select-String -Path $log -Pattern ': (warning|error) [A-Z]+[0-9]+' | Select-Object -First 20 | ForEach-Object { "  " + $_.Line.Trim() }
    Select-String -Path $log -Pattern 'Build succeeded|Build FAILED' | Select-Object -First 3 | ForEach-Object { "  " + $_.Line.Trim() }
}

if ($Step -eq "prep") {
    if (Test-Path $art) { Remove-Item -Recurse -Force $art }
    Copy-Item -Recurse C:\rc\qwt\artifacts $art
    Get-ChildItem $art | ForEach-Object { "ARTIFACT DIR " + $_.Name }
}

if ($Step -eq "wu") {
    Build "C:\rv3\src\wu11\windows-utils" "wu11-Release" "Release"
    $o = "C:\rv3\out\wu11-Release"
    if (Test-Path $o) { Remove-Item -Recurse -Force $o }
    New-Item -ItemType Directory -Force $o | Out-Null
    Copy-Item "$art\windows-utils\bin\windows-utils.dll" $o -Force
    Get-ChildItem "$o\*.dll" | ForEach-Object { "SHA256 wu11-Release {0} {1} ver={2}" -f $_.Name, (Get-FileHash $_.FullName).Hash.ToLower(), $_.VersionInfo.FileVersion }
    "QpsGetClientToken in header: " + [bool](Select-String -Path "$art\windows-utils\inc\pipe-server.h" -Pattern 'QpsGetClientToken' -Quiet)
}

if ($Step -eq "agent") {
    Build "C:\rv3\src\$Name\core-agent-windows" "agent-$Name-$Cfg" $Cfg
    $o = "C:\rv3\out\$Name-$Cfg"
    if (Test-Path $o) { Remove-Item -Recurse -Force $o }
    New-Item -ItemType Directory -Force $o | Out-Null
    foreach ($f in "qrexec-agent.exe", "qrexec-wrapper.exe", "qrexec-client-vm.exe") {
        if (Test-Path "$art\core-agent-windows\bin\$f") { Copy-Item "$art\core-agent-windows\bin\$f" $o -Force } else { "MISSING $f" }
    }
    Get-ChildItem "$o\*.exe" | ForEach-Object { "SHA256 $Name-$Cfg {0} {1} ver={2}" -f $_.Name, (Get-FileHash $_.FullName).Hash.ToLower(), $_.VersionInfo.FileVersion }
}
"RV3_BUILD_STEP_DONE $Step $Name $Cfg"
