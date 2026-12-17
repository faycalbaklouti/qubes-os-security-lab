#!/bin/bash
# Probe on stock packages, own throwaway qubes only (no lock, no dom0 change):
# which network adapter a clone of the Windows qube uses, and whether its traffic
# follows a netvm change while it runs. Mirrors configure_netvm() of
# qubes/tests/integ/network.py (test0 dummy with 192.168.123.45).
set -u
P=e2e-r1029t
T=fedora-44-xfce
TEST_IP=192.168.123.45
L=/root/e2e/RESUBMIT-V3-core-admin-1029
mkdir -p $L/logs
exec > >(tee -a $L/logs/probe-win.log) 2>&1
ts() { date -u +%FT%TZ; }
echo "== probe start $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' '; echo

ps1() {
  local enc
  enc=$(printf '%s' "$2" | iconv -t UTF-16LE | base64 -w0)
  timeout 120 qvm-run -p "$1" "powershell -NoProfile -EncodedCommand $enc"
  echo "  (exit $?)"
}

for n in fwa fwb; do
  qvm-check -q $P-$n 2>/dev/null || qvm-create --class AppVM --template $T --label red \
    --prop provides_network=True --prop netvm='' --prop memory=400 --prop maxmem=800 $P-$n
  qvm-features $P-$n service.network-manager ''
  qvm-check -q --running $P-$n || qvm-start $P-$n
  qvm-run -p -u root $P-$n "ip link add test0 type dummy 2>/dev/null; ip link set test0 up; ip addr replace $TEST_IP/24 dev test0; nft add ip qubes custom-input ip daddr $TEST_IP accept"
  echo "  $P-$n ip=$(qvm-prefs $P-$n ip) test0: $(qvm-run -p -u root $P-$n 'ip -br addr show test0')"
done

qvm-check -q $P-win 2>/dev/null || { echo "$(ts) cloning e2e-rcaw-win"; qvm-clone e2e-rcaw-win $P-win; }
qvm-prefs $P-win netvm $P-fwa
echo "$(ts) starting $P-win (netvm $P-fwa)"
qvm-start $P-win; echo "  start exit $? at $(ts); domid $(xl domid $P-win) stubdomain $(xl domid $P-win-dm)"
sleep 20
echo "-- vifs: guest [$(xl network-list $P-win | awk 'NR>1{print "backend="$2" state="$5}' | tr '\n' ' ')] stubdomain [$(xl network-list $P-win-dm | awk 'NR>1{print "backend="$2" state="$5}' | tr '\n' ' ')] stubdomain device/vif: [$(xenstore-list /local/domain/$(xl domid $P-win-dm)/device/vif 2>/dev/null | tr '\n' ' ')]"
echo "-- adapters:"
ps1 $P-win 'Get-NetAdapter | Format-Table -AutoSize Name,InterfaceDescription,Status,MacAddress | Out-String -Width 200; Get-NetIPAddress -AddressFamily IPv4 | Format-Table -AutoSize InterfaceAlias,IPAddress,PrefixOrigin | Out-String -Width 200'
echo "-- ping $TEST_IP through $P-fwa:"
ps1 $P-win "for (\$i=0; \$i -lt 30; \$i++) { if (Test-Connection -ComputerName $TEST_IP -Count 1 -Quiet) { 'reply after ' + \$i + ' s'; exit 0 }; Start-Sleep 1 }; 'no reply in 30 s'; exit 1"

echo "$(ts) qvm-prefs $P-win netvm $P-fwb"
qvm-prefs $P-win netvm $P-fwb; echo "  exit $?"
qvm-run -p -u root $P-fwa "ip link set test0 down"; echo "  test0 down in $P-fwa"
sleep 5
echo "-- vifs: guest [$(xl network-list $P-win | awk 'NR>1{print "backend="$2" state="$5}' | tr '\n' ' ')] stubdomain [$(xl network-list $P-win-dm | awk 'NR>1{print "backend="$2" state="$5}' | tr '\n' ' ')] stubdomain device/vif: [$(xenstore-list /local/domain/$(xl domid $P-win-dm)/device/vif 2>/dev/null | tr '\n' ' ')]"
echo "   domids: fwa=$(xl domid $P-fwa) fwb=$(xl domid $P-fwb)"
echo "-- ping $TEST_IP after the change (only $P-fwb has it):"
ps1 $P-win "for (\$i=0; \$i -lt 30; \$i++) { if (Test-Connection -ComputerName $TEST_IP -Count 1 -Quiet) { 'reply after ' + \$i + ' s'; exit 0 }; Start-Sleep 1 }; 'no reply in 30 s'; exit 1"
echo "-- adapters after:"
ps1 $P-win 'Get-NetAdapter | Format-Table -AutoSize Name,InterfaceDescription,Status,MacAddress | Out-String -Width 200; Get-NetIPAddress -AddressFamily IPv4 | Format-Table -AutoSize InterfaceAlias,IPAddress,PrefixOrigin | Out-String -Width 200'
echo "$(ts) shutting down $P-win"
qvm-shutdown --wait --timeout 600 $P-win; echo "  shutdown exit $?"
echo "== probe end $(ts)"
