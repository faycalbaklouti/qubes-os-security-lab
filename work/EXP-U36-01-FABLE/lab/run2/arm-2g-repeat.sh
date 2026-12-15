#!/bin/bash
D=/root/deferred-template-test
START=$(date '+%Y-%m-%d %H:%M:%S')
t() { printf '$ %s\n' "$1"; bash -c "$1" 2>&1; local rc=$?; [ $rc -eq 0 ] || echo "[exit status $rc]"; }
show() { t "qvm-ls --raw-data --fields NAME,STATE,TEMPLATE $1"; t "qvm-prefs $1 active_template"; t "qvm-tags $1 | xargs"; }
guest() { t "qvm-run --pass-io --no-gui $1 '$2'"; }
timed() { local s; s=$(date +%s); t "$1"; echo "(took $(( $(date +%s) - s )) s)"; }

echo "==== arm 2, section G repeated alone with the patched package (main fb2b66d8 plus the fix)"
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ), $(cat /etc/qubes-release)"
t "rpm -q qubes-core-dom0"
t "cd /usr/lib/python3.13/site-packages && sha256sum qubes/vm/appvm.py qubes/vm/dispvm.py"

echo
echo "=== G. Disposable template test-dvm (halted) with a running named disposable: template changed"
t "qvm-create --class AppVM --template fedora-44-xfce --label red test-dvm"
t "qvm-prefs test-dvm template_for_dispvms True"
t "qvm-create --class DispVM --template test-dvm --label red test-disp2"
t "qvm-start test-disp2"
show test-dvm
show test-disp2
guest test-disp2 "grep ^ID= /etc/os-release"
echo "--- G2. the change"
t "qvm-prefs test-dvm template debian-13-xfce"
show test-dvm
show test-disp2
echo "--- G3. shut down and start the disposable: it runs the new template"
timed "qvm-shutdown --wait test-disp2"
t "qvm-start test-disp2"
guest test-disp2 "grep ^ID= /etc/os-release"
timed "qvm-shutdown --wait test-disp2"
t "qvm-remove --force test-disp2 test-dvm"
t "journalctl -u qubesd --since '$START' --no-pager | grep -E 'Traceback|unhandled exception' | wc -l"
echo "==== end of arm 2, section G repeated $(date -u +%FT%TZ)"
