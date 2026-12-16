#!/bin/bash
set -u
D=/root/e2e/RV3VC2
LANE=RESUBMIT-V3-video-companion-2
CAM=e2e-rv3vc2-src
exec 9>/root/e2e/LOCK
flock -w 3600 9 || { echo "LOCK not free after 1 h, not starting"; exit 3; }
if rpm -q qubes-video-companion-dom0 >/dev/null; then echo "qubes-video-companion-dom0 already installed, not starting"; exit 3; fi
swaplog(){ echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }
wait_qubesd(){ for _ in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; echo "qubesd did not answer"; return 1; }
RPMV0=$(rpm -V qubes-core-dom0 | wc -l)
swaplog "START: QubesOS/qubes-video-companion#49 test_023 run in-process (qubesd stays up); qubes-video-companion-dom0 installed as rv3vc2base, rv3vc2fix, rv3vc2base; throwaway AppVM $CAM; also removing the leftover test-inst-* volumes of this lane's earlier qubes.tests run; boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run)"
cleanup(){
    echo "######## cleanup"
    systemctl is-active -q qubesd || { systemctl start qubesd; wait_qubesd; }
    qvm-shutdown --wait --timeout 120 $CAM 2>/dev/null; qvm-remove -f $CAM >/dev/null 2>&1
    if rpm -q qubes-video-companion-dom0 >/dev/null; then rpm -e --nodeps qubes-video-companion-dom0; systemctl restart qubesd; wait_qubesd; fi
    echo "package: $(rpm -q qubes-video-companion-dom0); qubesd: $(systemctl is-active qubesd)"
    echo "left: $(qvm-ls --raw-list | grep -cE 'rv3vc2|^test-inst-') qubes, $(lvs --noheadings -o lv_name qubes_dom0 | grep -cE 'rv3vc2|test-inst-') volumes; rpm -V qubes-core-dom0 lines: $RPMV0 before, $(rpm -V qubes-core-dom0 | wc -l) after"
    swaplog "END: $CAM removed, qubes-video-companion-dom0 removed ($(rpm -q qubes-video-companion-dom0)), qubesd $(systemctl is-active qubesd), left: $(qvm-ls --raw-list | grep -cE 'rv3vc2|^test-inst-') qubes and $(lvs --noheadings -o lv_name qubes_dom0 | grep -cE 'rv3vc2|test-inst-') volumes of this lane, rpm -V qubes-core-dom0: $RPMV0 lines before, $(rpm -V qubes-core-dom0 | wc -l) after (KSM run=$(cat /sys/kernel/mm/ksm/run))"
}
trap cleanup EXIT

echo "######## leftover volumes"
for x in $(xl list | awk '/^test-inst-/ {print $1}'); do xl destroy "$x"; done
for lv in $(lvs --noheadings -o lv_name qubes_dom0 | grep -E 'vm-test-inst-|vm-e2e-rv3vc2-|vm-e2e_rv3vc2_'); do lvremove -f "qubes_dom0/$lv" >/dev/null && echo "removed $lv"; done
rm -rf /var/lib/qubes/appvms/test-inst-* /var/lib/qubes/qubes-test.xml /var/lib/qubes/qubes-class-test.xml

qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop qrexec_timeout=600 $CAM || exit 1
N=0
for build in rv3vc2base rv3vc2fix rv3vc2base; do
    N=$((N+1))
    echo "######## arm $N: $build"
    rpm -Uvh --nodeps --oldpackage --replacepkgs $D/rpms/$build/qubes-video-companion-dom0-*.rpm 2>&1 | tail -1
    rpm -q qubes-video-companion-dom0
    echo "   extension: sha256 $(sha256sum /usr/lib/python3*/site-packages/qvc/__init__.py | cut -c1-16)"
    echo "   test: sha256 $(sha256sum /usr/lib/python3*/site-packages/qvctests/integ.py | cut -c1-16), $(grep -c test_023_webcam_malformed_qubesdb /usr/lib/python3*/site-packages/qvctests/integ.py) definition"
    systemctl restart qubesd; wait_qubesd
    qvm-check -q --running $CAM || qvm-start -q $CAM; qvm-check -q --running $CAM || { echo "FATAL: $CAM did not start"; exit 1; }
    qvm-run -q -p -u root --no-gui $CAM 'qubesdb-rm /webcam-devices/' >/dev/null 2>&1
    python3 $D/run023.py $CAM 2>&1 | tail -3 | cut -c1-220 | sed 's/^/   /'
    echo "   run023 exit ${PIPESTATUS[0]}"
done
