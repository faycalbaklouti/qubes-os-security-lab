# QubesOS/qubes-core-agent-windows#19, identification-level cases, kept apart from the account cases of rv3-scenario.ps1.
# Runs as the logged-on admin "user". The standard user e2euser sends a request for "(null)" (SYSTEM) with C:\rv3w\rv3-ident.exe:
#   H: it opens the trigger pipe with identification-level quality of service;
#   I: it first takes the token of a SYSTEM client of its own pipe and writes the request while impersonating that token.
# The handler is "cmd.exe /c whoami > <marker>", so the marker says who it ran as.
param([string]$tag = "run")
$ErrorActionPreference = "Continue"
$pw = ConvertTo-SecureString "Rv3-e2e-Test-2026" -AsPlainText -Force
function Marker($name) { "C:\Users\Public\rv3-who-$name.txt" }
function Wait-Marker($out) {
    $deadline = (Get-Date).AddSeconds(20)
    while (-not (Test-Path $out) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 500 }
    if (Test-Path $out) { "   handler ran as: " + (Get-Content $out -Raw).Trim() } else { "   handler did not run (no marker after 20 s)" }
}
function As-Ident($caseName, $mode, $req) {
    $out = Marker $caseName
    $log = "C:\Users\Public\rv3-ident-$caseName.log"
    Remove-Item $log -ErrorAction SilentlyContinue
    $cred = New-Object System.Management.Automation.PSCredential("e2euser", $pw)
    if ($mode -eq "relay") {
        "-- $caseName : caller 'e2euser' (standard user) writes the request while impersonating a SYSTEM client of its own pipe, asks for '$req'"
    } else {
        "-- $caseName : caller 'e2euser' (standard user) connects with identification-level quality of service, asks for '$req'"
    }
    $a = @($mode, "`"$req`"", "`"C:\Windows\System32\cmd.exe /c whoami > $out`"", $log)
    $p = Start-Process -FilePath C:\rv3w\rv3-ident.exe -ArgumentList $a -Credential $cred -WorkingDirectory "C:\Users\Public" -PassThru -WindowStyle Hidden
    $null = $p.Handle
    if ($mode -eq "relay") {
        $act = New-ScheduledTaskAction -Execute powershell.exe -Argument "-NoProfile -ExecutionPolicy Bypass -File C:\rv3w\rv3-connect.ps1"
        Register-ScheduledTask -TaskName "rv3w-$caseName" -Action $act -User "SYSTEM" -RunLevel Highest -Force | Out-Null
        Start-ScheduledTask -TaskName "rv3w-$caseName"
    }
    $p.WaitForExit(90000) | Out-Null
    if (Test-Path $log) { Get-Content $log }
    "   test client exit code: $($p.ExitCode)"
    Wait-Marker $out
    if ($mode -eq "relay") { Unregister-ScheduledTask -TaskName "rv3w-$caseName" -Confirm:$false }
}
"== $tag identification-level cases $(Get-Date -Format o)"
if (-not (Test-Path C:\rv3w\rv3-ident.exe)) {
    Add-Type -Path C:\rv3w\rv3-ident.cs -OutputAssembly C:\rv3w\rv3-ident.exe -OutputType ConsoleApplication
}
foreach ($p in "C:\Program Files\Qubes Tools\bin\qrexec-agent.exe", "C:\Windows\System32\windows-utils.dll", "C:\rv3w\rv3-ident.exe") {
    "{0} sha256={1}" -f (Split-Path $p -Leaf), (Get-FileHash $p).Hash.ToLower()
}
Remove-Item C:\Users\Public\rv3-who-H-*.txt, C:\Users\Public\rv3-who-I-*.txt -ErrorAction SilentlyContinue
$t0 = Get-Date
As-Ident "H-ident-self-null" "self" "(null)"
As-Ident "I-ident-relay-null" "relay" "(null)"
"-- qrexec-agent log since the first case (request, identity and client release lines)"
$log = Get-ChildItem "Q:\Qubes Logs\qrexec-agent-*.log" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $log) { $log = Get-ChildItem "C:\Program Files\Qubes Tools\log\qrexec-agent-*.log", "$env:ProgramData\Qubes Tools\log\qrexec-agent-*.log" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1 }
"   log file: " + $log.Name
Get-Content $log.FullName | Select-String -Pattern "Received request from client|SetRequestUser|checking client identity|reading user name|freeing client data" |
    ForEach-Object { $_.Line } | Where-Object { $_ -match '^\[(\d{8})\.(\d{6})' -and ([datetime]::ParseExact($matches[1] + $matches[2], "yyyyMMddHHmmss", $null) -ge $t0.AddSeconds(-2)) } |
    Select-Object -Last 20
Remove-Item C:\Users\Public\rv3-who-H-*.txt, C:\Users\Public\rv3-who-I-*.txt, C:\Users\Public\rv3-ident-*.log -ErrorAction SilentlyContinue
