#!/bin/bash
# QubesOS/qubes-video-companion#49 revision: stock (main + test commit), branch, stock again
set -u
D=/root/e2e/RV3VC2
LANE=RESUBMIT-V3-video-companion-2
CAM=e2e-rv3vc2-cam
TPL=e2e_rv3vc2_tpl
exec 9>/root/e2e/LOCK
flock -n 9 || { echo "LOCK held by someone else, not starting"; exit 3; }
if rpm -q qubes-video-companion-dom0 >/dev/null; then echo "qubes-video-companion-dom0 already installed, not starting"; exit 3; fi
swaplog(){ echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }
hdr(){ echo; echo "######## $*"; }
RPMV0=$(rpm -V qubes-core-dom0 | wc -l)
swaplog "START: QubesOS/qubes-video-companion#49 revision; qubes-video-companion-dom0 (not installed before) installed in turn as 4.3.5-1.rv3vc2base (main + test commit), 4.3.5-1.rv3vc2fix (branch), rv3vc2base again; qubesd restarted after each install and stopped while qubes.tests runs; throwaway template clone $TPL (of fedora-44-xfce, QVC VM package from main installed) and AppVM $CAM; boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run)"

wait_qubesd(){ for _ in $(seq 1 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; echo "qubesd did not answer"; return 1; }
cleanup(){
    hdr "cleanup"
    systemctl is-active -q qubesd || { systemctl start qubesd; wait_qubesd; }
    for q in $CAM $TPL; do qvm-shutdown --wait --timeout 120 $q 2>/dev/null; qvm-remove -f $q >/dev/null 2>&1; done
    if rpm -q qubes-video-companion-dom0 >/dev/null; then rpm -e --nodeps qubes-video-companion-dom0; systemctl restart qubesd; wait_qubesd; fi
    rm -f /var/lib/qubes/qubes-test.xml
    echo "package: $(rpm -q qubes-video-companion-dom0); qubesd: $(systemctl is-active qubesd)"
    echo "left: $(qvm-ls --raw-list | grep -cE 'rv3vc2|^test-inst-') qubes; rpm -V qubes-core-dom0 lines: $RPMV0 before, $(rpm -V qubes-core-dom0 | wc -l) after"
    swaplog "END: qubes-video-companion-dom0 removed ($(rpm -q qubes-video-companion-dom0)), qubesd $(systemctl is-active qubesd), throwaway qubes $CAM $TPL removed (left: $(qvm-ls --raw-list | grep -cE 'rv3vc2|^test-inst-')), rpm -V qubes-core-dom0: $RPMV0 lines before, $(rpm -V qubes-core-dom0 | wc -l) after (KSM run=$(cat /sys/kernel/mm/ksm/run))"
}
trap cleanup EXIT

hdr "environment"
rpm -q qubes-core-dom0 qubes-usb-proxy-dom0 xen-runtime kernel-qubes-vm 2>/dev/null
uname -r; echo "KSM run=$(cat /sys/kernel/mm/ksm/run)"

hdr "template clone with the QVC VM package from main"
qvm-clone -q fedora-44-xfce $TPL || exit 1
qvm-prefs $TPL qrexec_timeout 600
qvm-start -q $TPL || exit 1
for f in $D/rpms/vm/*.rpm $D/rpms/deps/*.rpm; do qvm-run -q -p -u root $TPL "mkdir -p /tmp/qvc; cat > /tmp/qvc/$(basename "$f")" < "$f"; done
qvm-run -p -u root $TPL 'dnf -y -q --disablerepo="*" --setopt=install_weak_deps=False install /tmp/qvc/*.rpm 2>&1 | tail -5; rpm -q v4l-utils qubes-video-companion qubes-video-companion-sender qubes-video-companion-receiver'
qvm-run -p -u root $TPL 'for s in /etc/qubes/post-install.d/*.sh; do "$s"; done >/dev/null 2>&1; echo post-install exit $?'
qvm-shutdown --wait --timeout 120 $TPL
echo "template features: $(qvm-features $TPL | grep -i qvc | tr '\n' ' ')"
if ! qvm-features $TPL | grep -q 'supported-rpc.qvc.Webcam'; then echo "FATAL: template does not advertise qvc.Webcam"; exit 1; fi

qvm-create -q --class AppVM --template $TPL --label red --prop netvm= --prop qrexec_timeout=600 $CAM || exit 1
echo "qrexec_timeout: $TPL $(qvm-prefs $TPL qrexec_timeout), $CAM $(qvm-prefs $CAM qrexec_timeout)"

W(){ qvm-run -q -p -u root --no-gui $CAM "$1"; }
show(){
    local T OUT RC
    T=$(date '+%Y-%m-%d %H:%M:%S'); sleep 1
    OUT=$(timeout 60 qvm-device webcam list 2>&1); RC=$?
    echo "   [$1] qvm-device webcam list -> exit $RC"
    echo "$OUT" | grep -v '^$' | head -4 | sed 's/^/       /'
    echo "   [$1] admin.vm.device.webcam.Available: $(timeout 60 qubesd-query -e dom0 admin.vm.device.webcam.Available $CAM </dev/null 2>&1 | tr '\0' '\n' | grep -oE "(description|_formats)='[^']*'" | tr '\n' ' ' | cut -c1-200)"
    sleep 2
    echo "   [$1] qubesd journal: $(journalctl -u qubesd --since "$T" --no-pager | grep -c Traceback) tracebacks; $(journalctl -u qubesd --since "$T" --no-pager | grep -oE '(RecursionError|ValueError|UnicodeDecodeError|qubesdb.Error|Error)[:(][^\n]{0,60}' | sort | uniq -c | tr '\n' ';' | cut -c1-240)"
    journalctl -u qubesd --since "$T" --no-pager | grep -E 'Invalid format|webcam' | grep -v Traceback | tail -n 2 | cut -c1-200 | sed 's/^/       journal: /'
}
cases(){
    qvm-check -q --running $CAM || qvm-start -q $CAM; qvm-check -q --running $CAM || { echo "FATAL: $CAM did not start"; exit 1; }
    local P=/webcam-devices/dev-video0
    rst(){ W 'qubesdb-rm /webcam-devices/ /qubes-usb-devices/2-1/' >/dev/null 2>&1; }
    rst; W "qubesdb-write $P/formats/0 640x480x30"; show "no parent (control)"
    rst; W "qubesdb-write /qubes-usb-devices/2-1/desc '046d:0825 Logitech Webcam_C270 2C83A9E0' /qubes-usb-devices/2-1/interfaces ':0e0100:' $P/parent usb:2-1 $P/formats/0 640x480x30"; show "parent usb:2-1 present (control)"
    rst; W "qubesdb-write $P/parent webcam:dev-video0"; show "parent webcam:dev-video0 (itself)"
    rst; W "qubesdb-write $P/parent nocolon"; show "parent without colon"
    rst; W "qubesdb-write $P/parent usb:$(printf '1%.0s' $(seq 60))"; show "parent usb:<60 digits>"
    rst; W "qubesdb-write $P/formats/0 640x480x30 $P/formats/1 \"\$(printf '\\377\\376640x480x30')\" $P/formats/2 320x240x15; qubesdb-read $P/formats/1 | od -An -c | head -1"; show "formats 640x480x30, \\377\\376640x480x30, 320x240x15"
    rst
    qvm-shutdown -q --wait --timeout 120 $CAM
}
integ(){
    local LOG=$D/logs/integ-$1.log RC
    echo "   qubes.tests: stopping qubesd"
    systemctl stop qubesd
    (cd /tmp && QUBES_TEST_TEMPLATES=$TPL timeout 3600 python3 $D/integ-run.py test_021_webcam_qvm_device test_022_webcam_qvm_device_resolution test_023_webcam_malformed_qubesdb) > $LOG 2>&1; RC=$?
    grep -E '^(Ran |OK|FAILED|ERROR:|FAIL:|[A-Za-z.]*(Error|Exception)\b)|\.\.\. ' $LOG | cut -c1-220 | sed 's/^/       /'
    echo "   qubes.tests exit $RC (full output: logs/integ-$1.log)"
    systemctl start qubesd; wait_qubesd
}
N=0
for build in rv3vc2base rv3vc2fix rv3vc2base; do
    N=$((N+1))
    hdr "arm $N: $build"
    rpm -Uvh --nodeps --oldpackage --replacepkgs $D/rpms/$build/qubes-video-companion-dom0-*.rpm 2>&1 | tail -1
    rpm -q qubes-video-companion-dom0
    echo "   extension: sha256 $(sha256sum /usr/lib/python3*/site-packages/qvc/__init__.py | cut -c1-16)"
    systemctl restart qubesd; wait_qubesd; echo "   qubesd restarted: $(systemctl is-active qubesd)"
    cases
    integ "$N-$build"
done
