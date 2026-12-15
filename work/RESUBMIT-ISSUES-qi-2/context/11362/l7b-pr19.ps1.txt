# QubesOS/qubes-core-agent-windows#19 scenario: a standard local user asks qrexec-agent
# to run the local handler of a qrexec call under another account.
# Run as the qube's admin user ("user"); it starts qrexec-client-vm.exe as the standard user e2euser.
param([string]$tag = "run")
$ErrorActionPreference = "Continue"
$client = "C:\Program Files\Qubes Tools\bin\qrexec-client-vm.exe"
$pw = ConvertTo-SecureString "L7-e2e-Test-2026" -AsPlainText -Force
$cred = New-Object System.Management.Automation.PSCredential("e2euser", $pw)
function Wait-Marker($out) {
    $deadline = (Get-Date).AddSeconds(25)
    while (-not (Test-Path $out) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 500 }
    if (Test-Path $out) { "   local handler ran as: " + (Get-Content $out -Raw).Trim() } else { "   local handler did not run (no $out after 25 s)" }
}
"== $tag $(Get-Date -Format o)"
"qrexec-agent.exe sha256: " + (Get-FileHash "C:\Program Files\Qubes Tools\bin\qrexec-agent.exe").Hash.ToLower()
"windows-utils.dll sha256: " + (Get-FileHash "C:\Windows\System32\windows-utils.dll").Hash.ToLower()
"qrexec-client-vm.exe sha256: " + (Get-FileHash $client).Hash.ToLower()
Remove-Item C:\Users\Public\l7-who-*.txt -ErrorAction SilentlyContinue
"-- regression: admin user 'user' (logged on) calls with its own name"
$out = "C:\Users\Public\l7-who-self.txt"
$args = "e2e-l7-mgmt|e2e.L7Echo|user|C:\Windows\System32\cmd.exe /c whoami > $out"
"   qrexec-client-vm.exe $args"
$p = Start-Process -FilePath $client -ArgumentList $args -WorkingDirectory "C:\Users\Public" -PassThru -Wait -WindowStyle Hidden
"   qrexec-client-vm exit code: $($p.ExitCode)"
Wait-Marker $out
"-- regression: a SYSTEM client (scheduled task as SYSTEM) asks for the default '(null)' handler account"
$out = "C:\Users\Public\l7-who-sys.txt"
$targ = "e2e-l7-mgmt|e2e.L7Echo|(null)|C:\Windows\System32\cmd.exe /c whoami > $out"
"   qrexec-client-vm.exe $targ"
$act = New-ScheduledTaskAction -Execute $client -Argument $targ -WorkingDirectory "C:\Users\Public"
Register-ScheduledTask -TaskName e2el7sys -Action $act -User "SYSTEM" -RunLevel Highest -Force | Out-Null
Start-ScheduledTask -TaskName e2el7sys
Wait-Marker $out
Unregister-ScheduledTask -TaskName e2el7sys -Confirm:$false
foreach ($req in @("(null)", "user", "E2EUSER")) {
    $safe = ($req -replace '[^A-Za-z0-9]', '_')
    $out = "C:\Users\Public\l7-who-$safe.txt"
    $args = "e2e-l7-mgmt|e2e.L7Echo|$req|C:\Windows\System32\cmd.exe /c whoami > $out"
    "-- caller: e2euser (standard user, not logged on); requested handler user: '$req'"
    "   qrexec-client-vm.exe $args"
    $p = Start-Process -FilePath $client -ArgumentList $args -Credential $cred -WorkingDirectory "C:\Users\Public" -PassThru -Wait -WindowStyle Hidden
    "   qrexec-client-vm exit code: $($p.ExitCode)"
    Wait-Marker $out
}
"-- qrexec-agent log (lines about e2e.L7Echo and client identity)"
$log = Get-ChildItem "Q:\Qubes Logs\qrexec-agent-*.log" | Sort-Object LastWriteTime | Select-Object -Last 1
"   log file: " + $log.Name
Get-Content $log.FullName | Select-String -Pattern "L7Echo|SetRequestUser|client token|user '" | Select-Object -Last 14 | ForEach-Object { $_.Line }
Remove-Item C:\Users\Public\l7-who-*.txt -ErrorAction SilentlyContinue
