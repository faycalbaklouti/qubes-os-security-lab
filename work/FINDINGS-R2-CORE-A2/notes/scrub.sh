set -e
S=/srv/lanes/FINDINGS-R2-CORE-A2/stage
rm -rf "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-issues__11371__limited-gui-domain" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option"; mkdir -p "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-issues__11371__limited-gui-domain" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/scripts" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/src/pvprobe" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/src/hvmmsr"
cp $S/u23f03/{events_probe.sh,scan_events.py,events-probe.log,events-scan.txt,f03-pool-volume-list-sys-gui.log,prep2.log,setup.log} "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/"
cp $S/u23f03/events-*-ev-*.txt $S/u23f03/events-sys-audio-ev-stats.err "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/"
cp $S/u23f02/{f02_check.sh,check-stock.log,f02_data.sh,data-path-stock.log} "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-issues__11371__limited-gui-domain/"
cp $S/u26/patch/0001-config-disable-xenoprof.patch $S/u26/poc/HASHES.txt "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/"
cp $S/u26/poc/logs/00-labboot.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/00-labboot.log"
cp $S/u26/poc/logs/02-apply-qubes-queue.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/02-apply-qubes-queue.log"
cp $S/u26/poc/logs/13-pvprobe-final/run.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/13-pvprobe-final.log"
cp $S/u26/poc/logs/14-hvmmsr-nested/run.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/14-hvmmsr-nested.log"
cp $S/u26/poc/logs/15-perf3bm-baremetal.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/15-baremetal-stock.log"
cp $S/u26/poc/logs/16-build-noxenoprof.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/16-build-noxenoprof.log"
cp $S/u26/poc/logs/17-regress-stock/run.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/17-regress-stock.log"
cp $S/u26/poc/logs/17-regress-patched/run.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/17-regress-patched.log"
cp $S/u26/poc/logs/18-reboot-noxenoprof.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/18-reboot-noxenoprof.log"
cp $S/u26/poc/logs/19-perf3bm-xsa296-debugregs.log "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/19-baremetal-xsa296-debugregs.log"
for f in apply.sh build.sh bld2.sh build_tests.sh mkpatch.sh reg.sh regress-dom0.sh regress-list.txt runmsr.sh runpv.sh runpv2.sh; do cp $S/u26/poc/scripts/$f "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/scripts/"; done
cp $S/u26/poc/src/expu26-pvprobe/main.c $S/u26/poc/src/expu26-pvprobe/Makefile "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/src/pvprobe/"
cp $S/u26/poc/src/expu26-hvmmsr/main.c $S/u26/poc/src/expu26-hvmmsr/Makefile "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/src/hvmmsr/"
cp $S/u26/poc/src/expu26-settarget.c "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/src/settarget.c"
find "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-issues__11371__limited-gui-domain" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option" -type f | while read f; do
  sed -i \
    -e 's|/srv/qubes-lab/runs/completion-20261212/EXP-U26|/srv/build/xen-audit|g' \
    -e 's|/root/completion-20261212/EXP-U26|/root/xen-audit|g' \
    -e 's|/root/e2e/EXP-U26|/root/e2e/xen-audit|g' \
    -e 's|/root/completion-20261212/EXP-U23|/root/admin-api-audit|g' \
    -e 's|EXP-U26 PV hypercall reachability probe|PV hypercall reachability probe|g' \
    -e 's|EXP-U26 HVM PMU event-select MSR read probe|HVM PMU event-select MSR read probe|g' \
    -e 's|EXP-U26: PV hypercall reachability probe|PV hypercall reachability probe|g' \
    -e 's|expu26-||g' \
    -e 's|the two expu26 tests|the two probe tests|g' \
    -e 's|host=<lab-host>|host=lab-host|g' \
    -e 's|host=perf3bm|host=bare-metal|g' \
    -e 's|ubuntu@ec2.internal|ubuntu@build-host|g' \
    -e 's|# EXP-U23 finding 02 check:|# Finding 02 check:|' \
    -e 's|# EXP-U23 finding 02 evidence|# Finding 02 evidence|' \
    -e 's|# EXP-U23 events/stats probe|# Events/stats probe|' \
    -e 's|(private nested Qubes OS 4.3.2 lab on aws3; KSM on at L0)|(private nested Qubes OS 4.3.2 lab; KSM on at L0)|' \
    "$f"
done
echo "=== remaining identifier hits:"
grep -rn -E "aws[0-9]|perf[23]bm|ip-172|172\.31\.|i-0[0-9a-f]{8,}|lanes4|e2e1|ec2\.internal|EXP-U|expu26|id_ed25519|ProxyCommand|/srv/e2e/lab" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-issues__11371__limited-gui-domain" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option" || echo "(none)"
echo "=== file list:"; cd /srv/lanes/FINDINGS-R2-CORE-A2/tracker && find proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list proofs/QubesOS__qubes-issues__11371__limited-gui-domain proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option -type f | sort | xargs wc -c | tail -60
echo "=== sanity: counts after scrub"; tail -n +2 "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/f03-pool-volume-list-sys-gui.log" | wc -l; wc -l < "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-core-admin__limited-gui-domain-stats-and-volume-list/events-sys-gui-ev-stats.txt"; grep -c "RESULT" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/17-regress-stock.log" "/srv/lanes/FINDINGS-R2-CORE-A2/tracker/proofs/QubesOS__qubes-vmm-xen__xenoprof-build-option/logs/17-regress-patched.log"
