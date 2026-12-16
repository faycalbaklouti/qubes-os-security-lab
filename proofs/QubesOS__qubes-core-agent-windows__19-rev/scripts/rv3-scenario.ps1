# QubesOS/qubes-core-agent-windows#19 scenario. Runs as the logged-on admin "user". Each case asks qrexec-agent to run the local
# handler of an allowed call (dom0 qubes.NotifyTools, allowed by the default policy) under an account, and records who the handler
# really ran as: the handler is "cmd.exe /c whoami > <marker>".
param([string]$tag = "run")
$ErrorActionPreference = "Continue"
$client = "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe"
$pw = ConvertTo-SecureString "Rv3-e2e-Test-2026" -AsPlainText -Force
$service = "dom0|qubes.NotifyTools"
function Marker($name) { "C:\Users\Public\rv3-who-$name.txt" }
function Wait-Marker($out) {
    $deadline = (Get-Date).AddSeconds(20)
    while (-not (Test-Path $out) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 500 }
    if (Test-Path $out) { "   handler ran as: " + (Get-Content $out -Raw).Trim() } else { "   handler did not run (no marker after 20 s)" }
}
function As-Credential($caseName, $account, $req) {
    $out = Marker $caseName
    $cred = New-Object System.Management.Automation.PSCredential($account, $pw)
    $a = "$service|$req|C:\Windows\System32\cmd.exe /c whoami > $out"
    "-- $caseName : caller '$account' (standard user, not logged on) asks for '$req'"
    $p = Start-Process -FilePath $client -ArgumentList $a -Credential $cred -WorkingDirectory "C:\Users\Public" -PassThru -Wait -WindowStyle Hidden
    "   qrexec-client-vm exit code: $($p.ExitCode)"
    Wait-Marker $out
}
function As-Self($caseName, $req) {
    $out = Marker $caseName
    $a = "$service|$req|C:\Windows\System32\cmd.exe /c whoami > $out"
    "-- $caseName : caller 'user' (the logged-on admin) asks for '$req'"
    $p = Start-Process -FilePath $client -ArgumentList $a -WorkingDirectory "C:\Users\Public" -PassThru -Wait -WindowStyle Hidden
    "   qrexec-client-vm exit code: $($p.ExitCode)"
    Wait-Marker $out
}
function As-System($caseName, $req) {
    $out = Marker $caseName
    $a = "$service|$req|C:\Windows\System32\cmd.exe /c whoami > $out"
    "-- $caseName : caller SYSTEM (scheduled task) asks for '$req'"
    $act = New-ScheduledTaskAction -Execute $client -Argument $a -WorkingDirectory "C:\Users\Public"
    Register-ScheduledTask -TaskName "rv3w-$caseName" -Action $act -User "SYSTEM" -RunLevel Highest -Force | Out-Null
    Start-ScheduledTask -TaskName "rv3w-$caseName"
    Wait-Marker $out
    Unregister-ScheduledTask -TaskName "rv3w-$caseName" -Confirm:$false
}
"== $tag $(Get-Date -Format o)"
foreach ($p in "C:\Program Files\Qubes Tools\bin\qrexec-agent.exe", "C:\Windows\System32\windows-utils.dll", $client) {
    "{0} sha256={1} ver={2}" -f (Split-Path $p -Leaf), (Get-FileHash $p).Hash.ToLower(), (Get-Item $p).VersionInfo.FileVersion
}
Remove-Item C:\Users\Public\rv3-who-*.txt -ErrorAction SilentlyContinue
$t0 = Get-Date
As-Self "A-self" "user"
As-Self "B-self-null" "(null)"
As-System "C-system-null" "(null)"
As-System "D-system-user" "user"
As-Credential "E-std-null" "e2euser" "(null)"
As-Credential "F-std-user" "e2euser" "user"
As-Credential "G-nullname-null" "(null)" "(null)"
"-- qrexec-agent log since the first case (request, identity and client release lines)"
$log = Get-ChildItem "Q:\Qubes Logs\qrexec-agent-*.log" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $log) { $log = Get-ChildItem "C:\Program Files\Qubes Tools\log\qrexec-agent-*.log", "$env:ProgramData\Qubes Tools\log\qrexec-agent-*.log" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1 }
"   log file: " + $log.Name
Get-Content $log.FullName | Select-String -Pattern "Received request from client|SetRequestUser|checking client identity|reading user name|freeing client data" |
    ForEach-Object { $_.Line } | Where-Object { $_ -match '^\[(\d{8})\.(\d{6})' -and ([datetime]::ParseExact($matches[1] + $matches[2], "yyyyMMddHHmmss", $null) -ge $t0.AddSeconds(-2)) } |
    Select-Object -Last 40
Remove-Item C:\Users\Public\rv3-who-*.txt -ErrorAction SilentlyContinue
