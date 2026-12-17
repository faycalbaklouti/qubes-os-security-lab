#!/bin/bash
# Second probe, stock packages, own throwaway qubes only (no lock, no dom0 change):
# wait until the Windows clone has its address and reaches the test IP through
# fwa, then change netvm to fwb while it runs and watch for two minutes.
set -u
P=e2e-r1029t
TEST_IP=192.168.123.45
L=/root/e2e/RESUBMIT-V3-core-admin-1029
exec > >(tee -a $L/logs/probe-win2.log) 2>&1
ts() { date -u +%FT%TZ; }
echo "== probe2 start $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' '; echo

ps1() {
  local enc
  enc=$(printf '%s' "$2" | iconv -t UTF-16LE | base64 -w0)
  timeout "${3:-120}" qvm-run -p --no-autostart "$1" "powershell -NoProfile -EncodedCommand $enc" 2>&1 | grep -v -E '^#< CLIXML|^<Objs|^Microsoft Windows|^\(c\) Microsoft|^C:\\Windows|^$'
  echo "  (exit ${PIPESTATUS[0]})"
}
vifs() { echo "-- $(ts) vifs: guest [$(xl network-list $P-win 2>/dev/null | awk 'NR>1{print "backend="$2" state="$5}' | tr '\n' ' ')] stubdomain [$(xl network-list $P-win-dm 2>/dev/null | awk 'NR>1{print "backend="$2" state="$5}' | tr '\n' ' ')]; fwa=$(xl domid $P-fwa) fwb=$(xl domid $P-fwb)"; }
ADDR='Get-NetAdapter | Format-Table -AutoSize Name,InterfaceDescription,Status,MacAddress | Out-String -Width 200; Get-NetIPAddress -AddressFamily IPv4 | Format-Table -AutoSize InterfaceAlias,IPAddress,PrefixOrigin | Out-String -Width 200; Get-NetRoute -AddressFamily IPv4 -DestinationPrefix 0.0.0.0/0 -ErrorAction SilentlyContinue | Format-Table -AutoSize InterfaceAlias,NextHop | Out-String -Width 200'
PING="for (\$i=0; \$i -lt WAIT; \$i++) { \$r = ping.exe -n 1 -w 1000 $TEST_IP | Select-String 'TTL='; if (\$r) { 'reply after ' + \$i + ' s: ' + \$r; exit 0 }; Start-Sleep 1 }; 'no reply in WAIT s'; exit 1"

for n in fwa fwb; do
  qvm-run -p -u root $P-$n "ip link set test0 up; ip addr replace $TEST_IP/24 dev test0"
done
qvm-prefs $P-win netvm $P-fwa
echo "$(ts) starting $P-win (netvm $P-fwa)"
qvm-start $P-win; echo "  start exit $? at $(ts)"
vifs
echo "-- QWT and drivers:"
ps1 $P-win 'Get-ItemProperty "HKLM:\SOFTWARE\Invisible Things Lab\Qubes Tools" -ErrorAction SilentlyContinue | Format-List | Out-String -Width 200; Get-PnpDevice -Class Net -PresentOnly | Format-Table -AutoSize FriendlyName,Status,InstanceId | Out-String -Width 250'
echo "-- waiting up to 180 s for a reply from $TEST_IP through $P-fwa:"
ps1 $P-win "${PING//WAIT/180}" 240
ps1 $P-win "$ADDR"

echo "$(ts) qvm-prefs $P-win netvm $P-fwb"
qvm-prefs $P-win netvm $P-fwb; echo "  exit $?"
qvm-run -p -u root $P-fwa "ip link set test0 down"; echo "  test0 down in $P-fwa"
vifs
echo "-- waiting up to 120 s for a reply from $TEST_IP (only $P-fwb has it now):"
ps1 $P-win "${PING//WAIT/120}" 180
ps1 $P-win "$ADDR"
vifs
echo "-- qubesdb seen by the guest network config:"
qvm-run -p --no-autostart $P-win 'type nul' >/dev/null 2>&1
echo "   dom0 view: ip=$(qvm-prefs $P-win ip) visible_gateway=$(qvm-prefs $P-win visible_gateway)"
echo "$(ts) shutting down $P-win"
qvm-shutdown --wait --timeout 600 $P-win; echo "  shutdown exit $?"
echo "== probe2 end $(ts)"
