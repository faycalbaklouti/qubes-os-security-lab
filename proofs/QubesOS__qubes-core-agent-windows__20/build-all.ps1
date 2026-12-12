# L7: build QWT userland components (base and PR variants) with the EWDK, using
# qubes-builderv2's local build script (qubesbuilder/plugins/build_windows/scripts/local/build.ps1).
$ErrorActionPreference = "Continue"
$drives = Get-PSDrive -PSProvider FileSystem
$ewdk = ($drives | Where-Object { Test-Path ($_.Root + "BuildEnv\SetupBuildEnv.cmd") } | Select-Object -First 1).Root
$src = "$HOME\Documents\QubesIncoming\e2e-l7-winmgmt\iso"
if (-not (Test-Path "$src\qwt\builderv2")) { $src = $null }
if (-not $ewdk -or -not $src) { Write-Output "EWDK='$ewdk' SRC='$src' not found"; exit 1 }
$env:EWDK_PATH = $ewdk.TrimEnd("\")
New-Item -ItemType Directory -Force C:\b\out, C:\b\logs | Out-Null
Start-Transcript -Path C:\b\logs\build-all.transcript.txt -Append

# powershell-yaml from the PowerShell Gallery nupkg (no network in this qube)
$mod = "$HOME\Documents\WindowsPowerShell\Modules\powershell-yaml\0.4.12"
if (-not (Test-Path $mod)) {
    New-Item -ItemType Directory -Force $mod | Out-Null
    Copy-Item "$src\powershell-yaml.nupkg" C:\b\py.zip -Force
    Expand-Archive C:\b\py.zip -DestinationPath $mod -Force
}
Import-Module powershell-yaml
Write-Output "EWDK=$ewdk SRC=$src"

$components = @("vmm-xen-windows-pvdrivers", "core-vchan-xen", "windows-utils", "core-qubesdb", "core-agent-windows", "gui-common", "gui-agent-windows")

function Build-One($root, $comp, $tag) {
    $env:QUBES_BUILDER = "$root\builderv2"
    $log = "C:\b\logs\$tag-$comp.log"
    Write-Output "=== $tag $comp $(Get-Date -Format o)"
    & powershell.exe -ExecutionPolicy Bypass -File "$root\builderv2\qubesbuilder\plugins\build_windows\scripts\local\build.ps1" "$root\$comp" "$root\artifacts" Release *> $log
    $rc = $LASTEXITCODE
    Write-Output "    rc=$rc log=$log"
    return $rc
}

function Collect($root, $tag) {
    $o = "C:\b\out\$tag"
    New-Item -ItemType Directory -Force $o | Out-Null
    Get-ChildItem "$root\artifacts" -Directory | ForEach-Object {
        if (Test-Path "$($_.FullName)\bin") { Copy-Item "$($_.FullName)\bin\*" $o -Force }
    }
    Get-FileHash "$o\*" -Algorithm SHA256 | ForEach-Object { "{0}  {1}" -f $_.Hash.ToLower(), (Split-Path $_.Path -Leaf) } | Set-Content "$o\SHA256SUMS.txt"
}

$base = "C:\b\base"
if (-not (Test-Path "$base\artifacts\core-agent-windows\bin\qrexec-agent.exe")) {
    robocopy "$src\qwt" $base /E /NFL /NDL /NJH /NJS | Out-Null
    foreach ($c in $components) { Build-One $base $c "base" | Out-Null }
}
Collect $base "base"

# variant => components replaced from $src\var\<variant>\<component>
$variants = [ordered]@{
    "pr11" = @("windows-utils", "core-agent-windows", "gui-agent-windows");
    "pr19" = @("windows-utils", "core-agent-windows");
    "pr20" = @("core-agent-windows");
    "pr21" = @("core-agent-windows");
    "pr15" = @("gui-agent-windows");
    "pr16" = @("gui-agent-windows")
}
foreach ($v in $variants.Keys) {
    $root = "C:\b\$v"
    if (Test-Path $root) { Remove-Item -Recurse -Force $root }
    robocopy "$src\qwt" $root /E /NFL /NDL /NJH /NJS | Out-Null
    robocopy "$base\artifacts" "$root\artifacts" /E /NFL /NDL /NJH /NJS | Out-Null
    foreach ($c in $variants[$v]) {
        if (Test-Path "$src\var\$v\$c") {
            Remove-Item -Recurse -Force "$root\$c"
            robocopy "$src\var\$v\$c" "$root\$c" /E /NFL /NDL /NJH /NJS | Out-Null
        }
    }
    foreach ($c in $components) {
        if ($variants[$v] -contains $c) { Build-One $root $c $v | Out-Null }
    }
    Collect $root $v
}
Get-ChildItem C:\b\out -Recurse -Include SHA256SUMS.txt | ForEach-Object { "## $($_.Directory.Name)"; Get-Content $_ }
Stop-Transcript
Compress-Archive -Path C:\b\out\*, C:\b\logs\* -DestinationPath C:\b\qwt-build-out.zip -Force
Write-Output "DONE"
