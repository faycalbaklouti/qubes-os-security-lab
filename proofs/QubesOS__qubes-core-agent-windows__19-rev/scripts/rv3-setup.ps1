# Runs as SYSTEM in the throwaway Windows qube: test accounts, agent debug log level, a copy of the stock files.
$ErrorActionPreference = "Continue"
$pw = ConvertTo-SecureString "Rv3-e2e-Test-2026" -AsPlainText -Force
foreach ($n in "e2euser", "(null)") {
    if (-not (Get-LocalUser -Name $n -ErrorAction SilentlyContinue)) {
        New-LocalUser -Name $n -Password $pw -PasswordNeverExpires -AccountNeverExpires | Out-Null
        Add-LocalGroupMember -Group "Users" -Member $n -ErrorAction SilentlyContinue
    }
    $u = Get-LocalUser -Name $n
    "account '{0}' sid={1} enabled={2} groups={3}" -f $u.Name, $u.SID, $u.Enabled, ((Get-LocalGroup | Where-Object { (Get-LocalGroupMember $_ -ErrorAction SilentlyContinue).Name -match [regex]::Escape("\" + $n) + '$' }).Name -join ",")
}
$key = "HKLM:\Software\Invisible Things Lab\Qubes Tools\qrexec-agent"
New-Item -Path $key -Force | Out-Null
Set-ItemProperty -Path $key -Name LogLevel -Type DWord -Value 4
"qrexec-agent LogLevel = " + (Get-ItemProperty -Path $key).LogLevel
New-Item -ItemType Directory -Force C:\rv3w\stock | Out-Null
$dest = @{ "windows-utils.dll" = "C:\Windows\System32"; "qrexec-agent.exe" = "C:\Program Files\Qubes Tools\bin" }
foreach ($f in $dest.Keys) {
    $p = Join-Path $dest[$f] $f
    if (-not (Test-Path "C:\rv3w\stock\$f")) { Copy-Item $p "C:\rv3w\stock\$f" }
    "stock {0} sha256={1} ver={2}" -f $f, (Get-FileHash "C:\rv3w\stock\$f").Hash.ToLower(), (Get-Item "C:\rv3w\stock\$f").VersionInfo.FileVersion
}
"UAC EnableLUA = " + (Get-ItemProperty "HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\System").EnableLUA
"Windows " + (Get-CimInstance Win32_OperatingSystem).Version + " " + (Get-CimInstance Win32_OperatingSystem).Caption
