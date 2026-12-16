set -u
C=test-clock; Q=test-call; D=/root/e2e/test; LANE=<lane>
vm() { q=$1; shift; timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d "$q" "$1" </dev/null 2>&1; }
put() { timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d "$1" "$2"; }
echo "== $(date -u +%FT%TZ) cleanup on $(hostname) (boot_id $(cat /proc/sys/kernel/random/boot_id)); clockvm [$(qubes-prefs clockvm)]"
qvm-shutdown --wait --timeout 120 $C $Q; echo "qvm-shutdown rc=$?"
for q in $C $Q; do qvm-remove -f $q > /dev/null 2>&1; echo "qvm-remove $q rc=$?"; done
rm -f $D/burst.out $D/qubes.GetDate.pr1016
echo "left over: qubes [$(qvm-ls --raw-list | grep -E '^test-c' | tr '\n' ' ')]; files in $D: $(ls $D | tr '\n' ' ')"
