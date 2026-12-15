param([string]$PatchedRelayCs)
$ErrorActionPreference = "Continue"

$ver = Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion"
Write-Output ("QWTNG_OS: {0} Build {1}.{2}" -f $ver.ProductName, $ver.CurrentBuild, $ver.UBR)

Write-Output "=== QWT-NG DISPLAY & PV DEVICES ==="
Get-PnpDevice -PresentOnly | Where-Object { $_.Class -in @("Display", "Net", "SCSIAdapter", "System") -and $_.FriendlyName -match "Qubes|Xen|IDD|Indirect" } |
    Select-Object Class, Status, FriendlyName, InstanceId | Format-Table -AutoSize | Out-String -Width 160

Write-Output "=== QWT-NG SERVICES ==="
Get-Service | Where-Object { $_.Name -match "Qubes|Qdb|Xen|Qwt" } |
    Select-Object Name, Status, StartType | Format-Table -AutoSize | Out-String -Width 160

Write-Output "=== QWT-NG IDD DISPLAY MODE CHECK ==="
Get-CimInstance Win32_VideoController | Select-Object Name, Status, CurrentHorizontalResolution, CurrentVerticalResolution, DriverVersion | Format-Table -AutoSize | Out-String -Width 160

$stockRelay = "C:\Program Files\Qubes Tools\bin\qubes-updates-relay.exe"
if (-not (Test-Path -LiteralPath $stockRelay)) {
    $stockRelay = Get-ChildItem -Path "C:\Program Files" -Recurse -Filter "qubes-updates-relay.exe" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
}
Write-Output "STOCK_RELAY=$stockRelay"
if ($stockRelay) {
    Write-Output ("STOCK_RELAY_SHA256=" + (Get-FileHash -LiteralPath $stockRelay -Algorithm SHA256).Hash.ToLower())
}

$work = "C:\u33-qwtng"
New-Item -ItemType Directory -Force $work | Out-Null
$fixedRelay = "$work\qubes-updates-relay-fixed.exe"
$csc = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /platform:x64 /target:exe /out:$fixedRelay $PatchedRelayCs
Write-Output ("CSC_EXIT=$LASTEXITCODE FIXED_EXISTS=" + (Test-Path -LiteralPath $fixedRelay))
if (Test-Path -LiteralPath $fixedRelay) {
    Write-Output ("FIXED_RELAY_SHA256=" + (Get-FileHash -LiteralPath $fixedRelay -Algorithm SHA256).Hash.ToLower())
    Write-Output "=== RUNNING QWT-NG RELAY SELFTEST ON FIXED BINARY ==="
    & $fixedRelay --selftest
}

function Register-ThisProcess {
    $me = [Diagnostics.Process]::GetCurrentProcess()
    $want = "$PID@" + $me.StartTime.ToUniversalTime().Ticks
    foreach ($view in @([Microsoft.Win32.RegistryView]::Registry64, [Microsoft.Win32.RegistryView]::Registry32)) {
        $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, $view)
        $sub = $base.CreateSubKey("SOFTWARE\Qubes\UpdatesProxy")
        $sub.SetValue("UpdaterPids", [string[]]@($want), [Microsoft.Win32.RegistryValueKind]::MultiString)
        $sub.Close()
        $base.Close()
    }
    Write-Output "REGISTERED_UPDATER_PID=$want"
}

function Unregister-ThisProcess {
    foreach ($view in @([Microsoft.Win32.RegistryView]::Registry64, [Microsoft.Win32.RegistryView]::Registry32)) {
        $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, $view)
        $sub = $base.OpenSubKey("SOFTWARE\Qubes\UpdatesProxy", $true)
        if ($sub) {
            try { $sub.DeleteValue("UpdaterPids", $false) } catch {}
            $sub.Close()
        }
        $base.Close()
    }
}

function Test-Relay([string]$Exe, [int]$Port, [string]$Label) {
    $env:QUBES_UPDATES_POOL = "0"
    Register-ThisProcess
    $log = "$work\relay-$Label-run.log"
    if (Test-Path $log) { Remove-Item -Force $log }
    $p = Start-Process -FilePath $Exe -ArgumentList @("--listen", "$Port", "--parent-pid", "$PID", "--log-file", $log) -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 2
    $cases = @(
        @("blocked_plain",     "GET http://evil.invalid/path HTTP/1.1`r`nHost: evil.invalid`r`nConnection: close`r`n`r`n"),
        @("bypass_userinfo",   "GET http://windowsupdate.com:80@evil.invalid/exfil HTTP/1.1`r`nHost: evil.invalid`r`nConnection: close`r`n`r`n"),
        @("bypass_query",      "GET http://evil.invalid?.windowsupdate.com HTTP/1.1`r`nHost: evil.invalid`r`nConnection: close`r`n`r`n"),
        @("bypass_fragment",   "GET http://evil.invalid#.windowsupdate.com HTTP/1.1`r`nHost: evil.invalid`r`nConnection: close`r`n`r`n"),
        @("bypass_pipeline",   "GET http://download.windowsupdate.com/a HTTP/1.1`r`nHost: download.windowsupdate.com`r`n`r`nGET http://evil.invalid/smuggled HTTP/1.1`r`nHost: evil.invalid`r`nConnection: close`r`n`r`n"),
        @("allowed_wu",        "GET http://download.windowsupdate.com/msdownload/update.cab HTTP/1.1`r`nHost: download.windowsupdate.com`r`nConnection: close`r`n`r`n")
    )
    foreach ($c in $cases) {
        $name = $c[0]
        $req = $c[1]
        try {
            $tcp = New-Object System.Net.Sockets.TcpClient("127.0.0.1", $Port)
            $tcp.ReceiveTimeout = 10000
            $st = $tcp.GetStream()
            $bytes = [Text.Encoding]::ASCII.GetBytes($req)
            $st.Write($bytes, 0, $bytes.Length)
            $st.Flush()
            $buf = New-Object byte[] 2048
            $n = $st.Read($buf, 0, $buf.Length)
            $resp = if ($n -gt 0) { ([Text.Encoding]::ASCII.GetString($buf, 0, $n) -split "`r?`n")[0..2] -join " | " } else { "(EOF 0 bytes)" }
            $tcp.Close()
            Write-Output ("{0} [{1}] => {2}" -f $Label, $name, $resp)
        } catch {
            Write-Output ("{0} [{1}] => ERR {2}" -f $Label, $name, $_.Exception.Message)
        }
    }
    if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Milliseconds 500
    if (Test-Path $log) {
        Write-Output "=== RELAY LOG $Label ==="
        Get-Content $log | Select-Object -Last 60
    }
    Unregister-ThisProcess
}

if ($stockRelay) {
    Test-Relay -Exe $stockRelay -Port 18082 -Label "STOCK"
}
if (Test-Path -LiteralPath $fixedRelay) {
    Test-Relay -Exe $fixedRelay -Port 18083 -Label "FIXED"
}
if ($stockRelay) {
    Test-Relay -Exe $stockRelay -Port 18084 -Label "REVERTED_STOCK"
}

Write-Output "=== TESTING SYSTEM-ONLY STAGING FOR guest_run_ps (U33-F08b) ==="
$stage = Join-Path $env:SystemRoot ("Temp\qwtng-stage-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $stage | Out-Null
$acl = New-Object System.Security.AccessControl.DirectorySecurity
$acl.SetAccessRuleProtection($true, $false)
$acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule("NT AUTHORITY\SYSTEM", "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow")))
$acl.AddAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule("BUILTIN\Administrators", "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow")))
Set-Acl -LiteralPath $stage -AclObject $acl
$probeScript = Join-Path $stage "probe.ps1"
$scriptBytes = [Text.Encoding]::UTF8.GetBytes("Write-Output 'STAGED_OK'")
[IO.File]::WriteAllBytes($probeScript, $scriptBytes)
$gotSha = (Get-FileHash -LiteralPath $probeScript -Algorithm SHA256).Hash.ToLower()
$aclRules = ((Get-Acl -LiteralPath $probeScript).Access | ForEach-Object { "$($_.IdentityReference):$($_.FileSystemRights):$($_.AccessControlType)" }) -join "; "
$stageOut = & $probeScript
Write-Output "STAGE_ACL=$aclRules"
Write-Output "STAGE_SHA=$gotSha STAGE_OUT=$stageOut"
Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
