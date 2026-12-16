set -e
cd /srv/lanes/FINDINGS-R2-CORE-A2/tracker
P1="proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list"
P2="proofs/QubesOS__qubes-issues__11371__limited-gui-domain"
P3="proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option"
find "$P1" "$P2" -type f | while read f; do
  sed -i \
    -e 's/e2e-u23-in1/gui-app-1/g' -e 's/e2e-u23-in2/gui-app-2/g' -e 's/e2e-u23-dvm/gui-dvm/g' \
    -e 's/e2e-u23-out1/other-app/g' -e 's/e2e-u23-out-dvm/other-dvm/g' -e 's/e2e-u23-out-net/other-net/g' -e 's/e2e-u23-out-tpl/other-template/g' \
    -e 's/e2e-u23-rmgmt/restore-mgmt/g' -e 's/e2e-u23-rip/restore-target/g' -e 's/e2e-u23-bk1/restored-app/g' -e 's/e2e-u23-store/restore-storage/g' \
    -e 's/e2e-u23-ndisp/other-disp/g' \
    -e 's/\bj2-pdf\b/old-test-1/g' -e 's/\bl1b-cl\b/old-test-2/g' -e 's/\bl1b-fw\b/old-test-3/g' -e 's/\bqdb-test\b/old-test-4/g' -e 's/\bqrx-src\b/old-test-5/g' -e 's/\bqrx-dst\b/old-test-6/g' \
    "$f"
done
for f in "$P1"/events-sys-gui-ev-e2e-u23-in1.txt "$P1"/events-sys-audio-ev-e2e-u23-in1.txt; do mv "$f" "$(echo "$f" | sed 's/e2e-u23-in1/gui-app-1/')"; done
find "$P3" -type f | while read f; do
  sed -i \
    -e 's/e2e-u26-bm-/probe-bm-/g' -e 's/e2e-u26-target/probe-target/g' -e 's/e2e-u26-msr/probe-msr/g' -e 's/e2e-u26-pv-/probe-pv-/g' -e 's/e2e-u26/probe/g' \
    -e 's/lab=u26/lab=qubes-lab/g' -e 's/\bu26-/reg-/g' \
    "$f"
done
echo "== leftovers:"; grep -rnoE "e2e-u2[36][-a-z0-9]*|\bu26[-a-z0-9]*|\b(j2-pdf|l1b-cl|l1b-fw|qdb-test|qrx-src|qrx-dst)\b" "$P1" "$P2" "$P3" | sort | uniq -c | head; echo "(end)"
echo "== counts intact:"; tail -n +2 "$P1/f03-pool-volume-list-sys-gui.log" | wc -l; wc -l < "$P1/events-sys-gui-ev-stats.txt"; grep -c "^RESULT" "$P3/logs/17-regress-stock.log" "$P3/logs/17-regress-patched.log"; ls "$P1" | grep gui-app-1
