param([string]$Variant, [string]$BuildNumber)
$ErrorActionPreference = "Continue"
Stop-Process -Name MSBuild,cl,link -Force -ErrorAction SilentlyContinue
$env:MSBUILDDISABLENODEREUSE = "1"
$drives = Get-PSDrive -PSProvider FileSystem
$ewdk = ($drives | Where-Object { Test-Path ($_.Root + "BuildEnv\SetupBuildEnv.cmd") } | Select-Object -First 1).Root
if (-not $ewdk) { Write-Output "ERROR: EWDK drive not found"; exit 1 }
$env:EWDK_PATH = $ewdk.TrimEnd("\")
$env:BUILD_NUMBER = $BuildNumber
$out = "C:\b\out\$Variant"
if (Test-Path $out) { Remove-Item -Recurse -Force $out }
New-Item -ItemType Directory -Force $out | Out-Null

$mod = "$HOME\Documents\WindowsPowerShell\Modules\powershell-yaml\0.4.12"
if (-not (Test-Path $mod)) {
    New-Item -ItemType Directory -Force $mod | Out-Null
    Copy-Item "C:\b\qwt\powershell-yaml.nupkg" C:\b\py.zip -Force
    Expand-Archive C:\b\py.zip -DestinationPath $mod -Force
}
Import-Module powershell-yaml
$env:QUBES_BUILDER = "C:\b\qwt\builderv2"

$pv = "C:\b\qwt\vmm-xen-windows-pvdrivers"
if (Test-Path "$pv\xenvbd") { Remove-Item -Recurse -Force "$pv\xenvbd" }
Push-Location $pv
tar -xzf C:\b\xenvbd-src.tgz
Pop-Location
foreach ($f in @("adapter.c", "adapter.h", "frontend.c", "ring.c", "target.c")) {
    Copy-Item "C:\b\variants\$Variant\$f" "$pv\xenvbd\src\xenvbd\$f" -Force
    "SOURCE variant=$Variant $f sha256=" + (Get-FileHash "$pv\xenvbd\src\xenvbd\$f").Hash.ToLower()
}

Write-Output "=== BUILDING variant=$Variant BUILD_NUMBER=$BuildNumber EWDK=$ewdk $(Get-Date -Format o)"
& powershell.exe -ExecutionPolicy Bypass -File "C:\b\qwt\builderv2\qubesbuilder\plugins\build_windows\scripts\local\build.ps1" $pv "C:\b\qwt\artifacts" Release *> "$out\build.log"
Write-Output "    rc=$LASTEXITCODE $(Get-Date -Format o)"

$pkg = "$pv\xenvbd\vs2022\Windows10Release\x64\package"
foreach ($f in @("xenvbd.sys", "xenvbd.pdb", "xenvbd.inf")) {
    if (Test-Path "$pkg\$f") { Copy-Item "$pkg\$f" $out -Force } else { Write-Output "MISSING $pkg\$f" }
}
if (Test-Path "$out\xenvbd.sys") {
    $i = Get-Item "$out\xenvbd.sys"
    "BUILT variant=$Variant xenvbd.sys ver=" + $i.VersionInfo.FileVersion + " size=" + $i.Length + " sha256=" + (Get-FileHash $i.FullName).Hash.ToLower()
}
$w = (Select-String -Path "$out\build.log" -Pattern ": warning " | Measure-Object).Count
$e = (Select-String -Path "$out\build.log" -Pattern ": error " | Measure-Object).Count
Write-Output "LOG variant=$Variant warnings=$w errors=$e"
Select-String -Path "$out\build.log" -Pattern "xenvbd\\src\\xenvbd\\.*: (warning|error) " | Select-Object -First 12 | ForEach-Object { $_.Line }
Select-String -Path "$out\build.log" -Pattern "Microsoft \(R\) C/C\+\+ Optimizing Compiler|Build succeeded|Build FAILED" | Select-Object -First 4 | ForEach-Object { $_.Line.Trim() }
Write-Output "BUILD_DONE $Variant"
