param([string]$v = "stock")
# Runs as SYSTEM: installs the files present in C:\rcaw\build\<v> over the stock QWT 4.3.0-1 files, or puts all stock files back.
$ErrorActionPreference = 'Continue'
$rpc = 'C:\Program Files\Qubes Tools\qubes-rpc-services'
New-Item -ItemType Directory -Force C:\rcaw\stock | Out-Null
foreach ($f in 'open-url.exe', 'vm-file-editor.exe') {
    if (-not (Test-Path "C:\rcaw\stock\$f")) { Copy-Item "$rpc\$f" "C:\rcaw\stock\$f" }
    $src = if ($v -eq 'stock') { "C:\rcaw\stock\$f" } else { "C:\rcaw\build\$v\$f" }
    if (Test-Path $src) { Copy-Item $src "$rpc\$f" -Force }
    $i = Get-Item "$rpc\$f"
    '{0,-14} {1,-20} {2} ver={3}' -f $v, $f, (Get-FileHash $i.FullName).Hash.ToLower(), $i.VersionInfo.FileVersion
}
