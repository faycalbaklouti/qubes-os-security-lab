set -u
P=test-wa; FW=$P-fw; C=$P-c
note() { echo "$(date -u +%FT%TZ) run NOTE $*" >> /root/e2e/SWAP.log; }
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) pkg=$(rpm -q qubes-core-dom0) ksm=$(cat /sys/kernel/mm/ksm/run)"
note "START: throwaway qubes $FW and $C (fedora-44-xfce, $FW has no netvm) for a check of a workaround on stock packages; no package change"
cleanup() {
  qvm-kill $C >/dev/null 2>&1; qvm-kill $FW >/dev/null 2>&1; sleep 2
  qvm-remove -f $C >/dev/null 2>&1; qvm-remove -f $FW >/dev/null 2>&1
  left=$(qvm-ls --raw-data --fields NAME | grep "^$P" | tr '\n' ' ')
  echo "== left on the host: ${left:-nothing}"
  note "END: left on the host: ${left:-nothing}; no package change"
}
trap cleanup EXIT
qvm-create --class AppVM --template fedora-44-xfce --label red $FW
qvm-prefs $FW provides_network True; qvm-prefs $FW netvm ''; qvm-prefs $FW memory 400; qvm-prefs $FW maxmem 0
qvm-create --class AppVM --template fedora-44-xfce --label red $C
qvm-prefs $C netvm $FW; qvm-prefs $C memory 400; qvm-prefs $C maxmem 0
qvm-start $FW && qvm-start $C
IP=$(qvm-prefs $C ip); CH=qbs-$(echo $IP | tr . -)
echo "client ip $IP"
sleep 5
echo "== 1. client running with the default rules:"; qubesdb-multiread -d $FW /qubes-firewall/$IP/
qvm-shutdown --wait $C
qvm-firewall $C reset
qvm-firewall $C add --before 0 accept dsthost=203.0.113.10 proto=udp dstports=9999
qvm-firewall $C del --rule-no 1
qvm-firewall $C add drop
echo "== client rules now (qvm-firewall list):"; qvm-firewall $C list
echo "== 2. client halted, rules tightened: the net qube's QubesDB (dom0: qubesdb-multiread -d <net qube> /qubes-firewall/<ip>/):"; qubesdb-multiread -d $FW /qubes-firewall/$IP/
echo "== 2b. the chain in the net qube:"; qvm-run -p -u root $FW "nft list chain ip qubes-firewall $CH" < /dev/null 2>&1
echo "== 3. workaround: restart the net qube"; qvm-shutdown --wait $FW && qvm-start $FW; sleep 5
echo "== 4. after the restart, QubesDB:"; qubesdb-multiread -d $FW /qubes-firewall/$IP/; echo "multiread rc=$?"
echo "== 4b. after the restart, the chain:"; qvm-run -p -u root $FW "nft list chain ip qubes-firewall $CH" < /dev/null 2>&1; echo "nft rc=$?"
echo "== 5. start the client again: its new rules"; qvm-start $C; sleep 8; qubesdb-multiread -d $FW /qubes-firewall/$IP/
qvm-run -p -u root $FW "nft list chain ip qubes-firewall $CH" < /dev/null 2>&1
echo WA-DONE
