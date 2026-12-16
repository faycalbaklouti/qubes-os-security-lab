param([string]$Action, [string]$Sys = '')
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$dst = "$env:SystemRoot\System32\drivers\xenvbd.sys"
$bak = "$dst.stock"
$old = "$dst.old"
function Show([string]$Tag) {
    $i = Get-Item -LiteralPath $dst
    "$Tag xenvbd.sys ver=" + $i.VersionInfo.FileVersion + " size=" + $i.Length + " sha256=" + (Get-FileHash -LiteralPath $dst).Hash.ToLower() + " sig=" + (Get-AuthenticodeSignature -FilePath $dst).Status
}
Show 'BEFORE'
if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Force }
if ($Action -eq 'install') {
    $subject = 'CN=xenvbd local test signing'
    $cert = Get-ChildItem Cert:\LocalMachine\My | Where-Object { $_.Subject -eq $subject } | Select-Object -First 1
    if (-not $cert) {
        $cert = New-SelfSignedCertificate -Type CodeSigningCert -Subject $subject -KeyUsage DigitalSignature -CertStoreLocation Cert:\LocalMachine\My
    }
    $cer = 'C:\sgtest\test-signing.cer'
    Export-Certificate -Cert $cert -FilePath $cer -Force | Out-Null
    & certutil.exe -addstore -f Root $cer | Out-Null
    & certutil.exe -addstore -f TrustedPublisher $cer | Out-Null
    'UNSIGNED_BUILD sha256=' + (Get-FileHash -LiteralPath $Sys).Hash.ToLower()
    Set-AuthenticodeSignature -FilePath $Sys -Certificate $cert -HashAlgorithm SHA256 | Out-Null
    $sig = Get-AuthenticodeSignature -FilePath $Sys
    if ($sig.Status -ne 'Valid') { throw "signing failed: $($sig.Status) $($sig.StatusMessage)" }
    if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $dst -Destination $bak -Force }
    Move-Item -LiteralPath $dst -Destination $old -Force
    Copy-Item -LiteralPath $Sys -Destination $dst -Force
} elseif ($Action -eq 'revert') {
    if (-not (Test-Path -LiteralPath $bak)) { throw 'no stock backup to restore' }
    Move-Item -LiteralPath $dst -Destination $old -Force
    Copy-Item -LiteralPath $bak -Destination $dst -Force
} else {
    throw "unknown action $Action"
}
Show 'AFTER'
$bcd = (bcdedit.exe /enum '{current}' | Select-String 'testsigning') -join ' '
if ($bcd -notmatch 'Yes') {
    & bcdedit.exe /set testsigning on | Out-Null
    $bcd = 'testsigning enabled now'
}
'BCD ' + $bcd
'SWAP_GUEST_DONE ' + $Action
