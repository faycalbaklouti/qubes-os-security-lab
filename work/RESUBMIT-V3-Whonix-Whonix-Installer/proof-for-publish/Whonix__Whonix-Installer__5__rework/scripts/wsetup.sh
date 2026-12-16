#!/bin/bash
# wsetup.sh: prepare the Windows VM for Whonix/Whonix-Installer#5 (copy builds + planted binary, versions, VT-x state)
W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e
S="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $W/vm/win-build.key -p 22491 user@127.0.0.1"
C="scp -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i $W/vm/win-build.key -P 22491"
$S 'powershell -NoProfile -Command "New-Item -ItemType Directory -Force C:\l7b | Out-Null"'
$C $W/WhonixInstaller-base.exe $W/WhonixInstaller-pr5.exe $W/VBoxManage-planted.exe user@127.0.0.1:C:/l7b/
$S 'powershell -NoProfile -Command "Get-FileHash C:\l7b\*.exe | ForEach-Object { $_.Hash.ToLower() + \"  \" + (Split-Path $_.Path -Leaf) }; (Get-CimInstance Win32_OperatingSystem).Caption + \" \" + (Get-CimInstance Win32_OperatingSystem).Version; \"VT-x/virtualization firmware enabled: \" + (Get-CimInstance Win32_Processor).VirtualizationFirmwareEnabled; \"hypervisor present: \" + (Get-CimInstance Win32_ComputerSystem).HypervisorPresent; Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard | ForEach-Object { \"VBS status: \" + $_.VirtualizationBasedSecurityStatus }; Test-Path \"C:\Program Files\Oracle\VirtualBox\VBoxManage.exe\""'
