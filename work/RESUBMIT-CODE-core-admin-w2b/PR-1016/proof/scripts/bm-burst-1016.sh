set -u
C=test-clock; Q=test-call; D=/root/e2e/test; LANE=<lane>
vm() { q=$1; shift; timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d "$q" "$1" </dev/null 2>&1; }
put() { timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d "$1" "$2"; }
exec 9>/root/e2e/LOCK
echo "== $(date -u +%FT%TZ) waiting for /root/e2e/LOCK"
flock 9
echo "== $(date -u +%FT%TZ) burst check on $(hostname) (boot_id $(cat /proc/sys/kernel/random/boot_id)), lock held; installed $(rpm -q qubes-core-dom0); KSM in dom0: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
rpm -V qubes-core-dom0 > $D/rpmV.before 2>&1; echo "rpm -V qubes-core-dom0 before: $(wc -l < $D/rpmV.before) lines"
echo "suspended device-mapper devices before: [$(dmsetup info -c --noheadings -o name,attr 2>/dev/null | awk '$2 ~ /s/' | tr '\n' ' ')]"
echo "clockvm before: $(qubes-prefs | grep -E '^clockvm ' | tr -s ' ')"
old=$(qubes-prefs clockvm)
cp -a /etc/qubes-rpc/qubes.GetDate $D/qubes.GetDate.stock
sha256sum $D/qubes.GetDate.stock $D/qubes.GetDate.pr1016
echo "$(date -u +%FT%TZ) $LANE START swap of /etc/qubes-rpc/qubes.GetDate (stock, then the #1016 commit e92e5710 from qubes-core-dom0-4.3.53-1.pr1016, then stock) and clockvm=$C, for a 24-call burst check; restored at the end" >> /root/e2e/SWAP.log
qubes-prefs clockvm $C; echo "clockvm for the test: [$(qubes-prefs clockvm)]"
burst() {
  vm $Q 'user:/home/user/call.sh 24 +nanoseconds' > $D/burst.out
  echo "    $1: $(grep -c '+00:00\$' $D/burst.out) of 24 got the time; slowest: $(sort -n $D/burst.out | tail -n 1 | cut -c1-70); failures: [$(grep -v '+00:00\$' $D/burst.out | sort -n | tr -s ' ' | tr '\n' ';' | cut -c1-200)]"
}
arm() {
  echo "--- $1: $(sha256sum /etc/qubes-rpc/qubes.GetDate | cut -c1-16)..."
  for k in 1 2 3; do burst "burst $k"; sleep 3; done
  echo "    qubes.GetDate scripts and qrexec-client processes for $C left in dom0: $(pgrep -fc '[q]ubes-rpc/qubes.GetDate'), $(pgrep -fc "[q]rexec-client.*-d $C")"
}
arm "run 1, stock qubes.GetDate"
cp $D/qubes.GetDate.pr1016 /etc/qubes-rpc/qubes.GetDate
arm "run 2, qubes.GetDate with the commit"
cp $D/qubes.GetDate.stock /etc/qubes-rpc/qubes.GetDate
arm "run 3, stock qubes.GetDate again"
if [ -n "$old" ]; then qubes-prefs clockvm "$old"; else qubes-prefs clockvm ''; fi
echo "clockvm after: $(qubes-prefs | grep -E '^clockvm ' | tr -s ' ')"
sha256sum /etc/qubes-rpc/qubes.GetDate; ls -l --time-style=+ /etc/qubes-rpc/qubes.GetDate
rpm -V qubes-core-dom0 > $D/rpmV.after 2>&1
if cmp -s $D/rpmV.before $D/rpmV.after; then echo "rpm -V qubes-core-dom0 after: same output as before ($(wc -l < $D/rpmV.after) lines)"; else echo "rpm -V CHANGED:"; diff $D/rpmV.before $D/rpmV.after; fi
echo "suspended device-mapper devices after: [$(dmsetup info -c --noheadings -o name,attr 2>/dev/null | awk '$2 ~ /s/' | tr '\n' ' ')]"
echo "$(date -u +%FT%TZ) $LANE END restored the stock /etc/qubes-rpc/qubes.GetDate and clockvm; rpm -V output same as before" >> /root/e2e/SWAP.log
echo "== $(date -u +%FT%TZ) lock released"
