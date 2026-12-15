
set -u
r() { printf '$ %s\n' "$1"; eval "$1"; rc=$?; [ $rc -eq 0 ] || printf '[rc=%d]\n' $rc; }
cleanup() { for q in ip-clone ip-orig; do if qvm-check -q "$q" 2>/dev/null; then qvm-shutdown -q --wait --timeout 120 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null; qvm-remove -q -f "$q"; fi; done; }
trap cleanup EXIT
for q in ip-orig ip-clone; do if qvm-check -q "$q" 2>/dev/null; then echo "NAME IN USE: $q"; trap - EXIT; exit 9; fi; done
echo "# $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
r 'cat /etc/qubes-release'
r 'rpm -q qubes-core-dom0 qubes-core-admin-client'
r "qvm-run -q -p sys-firewall 'rpm -q qubes-core-agent-networking'"
echo
r 'qvm-create --class AppVM --template fedora-44-xfce --label red ip-orig'
echo "# settings this virtual test machine needs to start qubes (not part of the steps)"
r "qvm-prefs ip-orig guivm ''"
r 'qvm-prefs ip-orig memory 600'
r 'qvm-prefs ip-orig maxmem 1000'
r 'qvm-prefs ip-orig qrexec_timeout 1200'
r "qvm-prefs ip-orig kernelopts 'swiotlb=2048 xen_scrub_pages=0'"
echo
r 'qvm-prefs ip-orig netvm'
r 'qvm-prefs ip-orig ip 10.137.0.233'
r 'qvm-firewall ip-orig add action=drop'
r 'qvm-firewall ip-orig del --rule-no 0'
r 'qvm-firewall ip-orig list'
r 'qvm-start ip-orig'
r 'qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000'
echo
r 'qvm-clone ip-orig ip-clone'
r 'qvm-prefs ip-clone ip'
r 'qvm-firewall ip-clone reset'
r 'qvm-firewall ip-clone list'
r 'qvm-start ip-clone'
r 'qvm-ls --fields NAME,STATE,NETVM,IP ip-orig ip-clone'
r 'qubesdb-read -d sys-firewall /qubes-firewall/10.137.0.233/0000'
r 'qvm-firewall ip-orig list'
echo
echo "# Clean-up"
r 'qvm-shutdown -q --wait --timeout 120 ip-clone ip-orig'
r 'qvm-remove -q -f ip-clone ip-orig'
trap - EXIT
r "qvm-ls --raw-list | grep -c '^ip-'"
echo "# $(date -u +%FT%TZ) end"
