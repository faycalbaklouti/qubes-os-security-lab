set -u
r() { printf '$ %s\n' "$1"; eval "$1" < /dev/null; rc=$?; [ $rc -eq 0 ] || printf '[rc=%d]\n' $rc; }
for q in ip-orig ip-clone; do if qvm-check -q "$q" 2>/dev/null; then echo "NAME IN USE: $q"; exit 9; fi; done
trap 'qvm-remove -q -f ip-clone ip-orig 2>/dev/null' EXIT
echo "# $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
r 'rpm -q qubes-core-dom0 qubes-core-admin-client'
r 'qvm-create --class AppVM --template fedora-44-xfce --label red ip-orig'
r 'qvm-prefs ip-orig ip 10.137.0.233'
r 'qvm-clone ip-orig ip-clone'
r 'qvm-prefs ip-clone ip'
r 'qvm-prefs --default ip-clone ip'
r 'qvm-prefs ip-clone ip'
r 'qvm-prefs ip-orig ip'
r 'qvm-remove -q -f ip-clone ip-orig'
trap - EXIT
r "qvm-ls --raw-list | grep -c '^ip-'"
echo "# $(date -u +%FT%TZ) end"
