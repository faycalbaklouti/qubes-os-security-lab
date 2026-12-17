#!/bin/bash
# usage: win-arm.sh <label>   (clone of a Windows qube with Qubes Windows Tools, qubesd running)
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/lib.sh
label=$1
ps1() {
  local enc
  enc=$(printf '%s' "$2" | iconv -t UTF-16LE | base64 -w0)
  timeout "${3:-120}" qvm-run -p --no-autostart "$1" "powershell -NoProfile -EncodedCommand $enc" 2>&1 | grep -v -E '^#< CLIXML|^<Objs|^Microsoft Windows|^\(c\) Microsoft|^C:\\Windows|^$'
  echo "  (exit ${PIPESTATUS[0]})"
}
ready() {
  local i
  for i in $(seq 1 60); do
    timeout 30 qvm-run -p --no-autostart "$1" "cd" >/dev/null 2>&1 && { echo "  $(hm) $1 answers qrexec (try $i)"; return 0; }
    sleep 5
  done
  echo "  $(hm) $1 does not answer qrexec"; return 1
}
ADDR='Get-NetAdapter | Format-Table -AutoSize Name,InterfaceDescription,Status | Out-String -Width 200; Get-NetIPAddress -AddressFamily IPv4 | Format-Table -AutoSize InterfaceAlias,IPAddress,PrefixOrigin | Out-String -Width 200'
PING="for (\$i=0; \$i -lt WAIT; \$i++) { \$r = ping.exe -n 1 -w 1000 $TEST_IP | Select-String 'TTL='; if (\$r) { 'reply after ' + \$i + ' s: ' + \$r; exit 0 }; Start-Sleep 1 }; 'no reply in WAIT s'; exit 1"
say "Windows arm $label: $(rpm -q xen-libs xen-hvm-stubdom-linux-full | tr '\n' ' ')"
netup
qvm-prefs $WIN netvm $A
step qvm-start $WIN
ready $WIN
domids; vifs $WIN; dmvifs $WIN
echo "-- reply from $TEST_IP through $A:"
ps1 $WIN "${PING//WAIT/180}" 240
ps1 $WIN "$ADDR"
step qvm-prefs $WIN netvm $B
testip $A down
sleep 5; ready $WIN; domids; vifs $WIN; dmvifs $WIN
WIP=$(qvm-prefs $WIN ip)
echo "routes for $WIP: $A [$(qvm-run -p -u root $A "ip -o route show to $WIP" | tr -s ' ')] $B [$(qvm-run -p -u root $B "ip -o route show to $WIP" | tr -s ' ')]"
echo "-- reply from $TEST_IP (only $B has it), 60 s, unassisted:"
ps1 $WIN "${PING//WAIT/60}" 120
ps1 $WIN "$ADDR"
echo "-- after restarting network-setup.exe:"
ps1 $WIN '& "C:\Program Files\Qubes Tools\bin\network-setup.exe"; "network-setup exit code $LASTEXITCODE"'
ps1 $WIN "${PING//WAIT/60}" 120
ps1 $WIN "$ADDR"
testip $A up
step qvm-shutdown --wait --timeout 600 $WIN
