#!/bin/bash
# Fix-commit (cc44824) arm on a bare-metal Qubes OS 4.3.2 host, after the virtual-machine lab was lost:
# the commit's own 8-test suite through qubes.tests.run (needs qubesd stopped), on a throwaway clone
# of debian-13-xfce. The test base reads its default net qube from the copied qubes.xml and this host
# has none, so a throwaway net qube is named in qubes-class-test.xml (the test-only copy the test base
# prefers); the host's qubes.xml and prefs are not changed. Holds /root/e2e/LOCK for the whole run;
# dom0 is restored (test package removed, stock has none) before the lock is released.
set -u
W=/root/e2e/RV3SSH
SRC=debian-13-xfce
T=e2e-rv3ssh-d13
N=e2e-rv3ssh-net
LANE=RESUBMIT-V3-app-linux-split-ssh
F=qubes-split-ssh_1.1.0-1+deb13u1+fix_all.deb
DP=qubes-split-ssh-dom0-1.1.0-1.fix.fc41.noarch.rpm
HOSTXML=/var/lib/qubes/qubes.xml
CLASSXML=/var/lib/qubes/qubes-class-test.xml
OUT=$W/logs/tests-baremetal-debian-13-2-fix.log
mkdir -p $W/logs
exec 9>/root/e2e/LOCK
echo "$(date -u +%FT%TZ) waiting for LOCK" >> $W/logs/PROGRESS
flock 9
BID=$(cat /proc/sys/kernel/random/boot_id)
KSM=$(cat /sys/kernel/mm/ksm/run)
swaplog() { echo "$(date -u +%FT%TZ) $LANE $* (boot_id $BID, KSM run=$KSM)" >> /root/e2e/SWAP.log; }
hdr() { echo "## $1 $(date -u +%FT%TZ)  dom0: $(cat /etc/qubes-release), $(rpm -q qubes-core-dom0), Xen $(xl info | awk '/xen_version/{print $3}'), dom0 KSM run=$KSM, boot_id $BID"; }
prog() { echo "$(date -u +%FT%TZ) $*" >> $W/logs/PROGRESS; }

swaplog "START: split-ssh PR-3 fix-commit test suite via qubes.tests.run with qubesd stopped, throwaway template $T (clone of $SRC) and net qube $N (no uplink, named only in the test-only $CLASSXML), dom0 test package ${DP%.rpm} (stock: not installed), holding LOCK"
prog START
{
hdr "fix-commit arm: template $T (clone of $SRC), build fix (commit cc44824)"
cd $W/pkgs && sha256sum -c SHA256SUMS || { echo "ABORT: package checksum"; exit 3; }
[ -e $CLASSXML ] && { echo "ABORT: $CLASSXML exists already"; exit 3; }
qvm-clone $SRC $T || { echo "ABORT: clone"; exit 3; }
timeout 600 qvm-start $T || { echo "ABORT: start $T"; exit 3; }
timeout 900 qvm-run -p --no-gui -u root $T "mkdir -p /root/pkgs && cat > /root/pkgs/$F" < $W/pkgs/$F
timeout 900 qvm-run -p --no-gui -u root $T "cd /root/pkgs && sha256sum $F && dpkg -i $F 2>&1 | tail -1; dpkg-query -W -f '\${Package} \${Version} \${Status}\n' qubes-split-ssh | grep 'install ok installed' && grep -n 'ssh-add-option\" \\]' /usr/lib/split-ssh/start-agent /usr/bin/split-ssh" || { echo "ABORT: install in $T"; timeout 300 qvm-shutdown --wait $T; exit 3; }
timeout 300 qvm-shutdown --wait $T
qvm-create -C AppVM -t $T -l red --prop provides_network=True --prop netvm= $N || { echo "ABORT: create $N"; exit 3; }
echo "== dom0 test package"
rpm -Uvh $W/pkgs/$DP 2>&1 | tail -1
rpm -q qubes-split-ssh-dom0 && rpm -V qubes-split-ssh-dom0 && echo "rpm -V clean"
f=$(rpm -ql qubes-split-ssh-dom0 | grep 'splitssh/tests.py$'); sha256sum "$f"
echo "tests in the package: $(grep -c '    def test_' "$f")"
for i in $(seq 120); do pgrep -f '^/usr/bin/python3 /usr/bin/qvm-(create|clone|remove|start)' >/dev/null || break; sleep 5; done
systemctl stop qubesd
echo "host qubes.xml before: $(sha256sum $HOSTXML)"
python3 - "$HOSTXML" "$CLASSXML" "$N" <<'PY'
import sys
import lxml.etree
src, dst, netvm = sys.argv[1:]
tree = lxml.etree.parse(src)
props = tree.getroot().find("properties")
for p in props.findall("property[@name='default_netvm']"):
    props.remove(p)
lxml.etree.SubElement(props, "property", name="default_netvm").text = netvm
tree.write(dst, encoding="utf-8", xml_declaration=True, pretty_print=True)
print("test-only default_netvm:", netvm)
PY
echo "\$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=$T python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_$T"
QUBES_TEST_TEMPLATES=$T timeout 7200 python3 -m qubes.tests.run -v splitssh.tests/TC_00_Direct_$T
echo "(exit $?)"
rm -f $CLASSXML
echo "host qubes.xml after:  $(sha256sum $HOSTXML)"
systemctl start qubesd
hdr "tests done"
} > $OUT 2>&1
prog "tests block rc=$?"

{
hdr "restore"
rm -f $CLASSXML
systemctl is-active qubesd >/dev/null || systemctl start qubesd
for i in $(seq 60); do timeout 20 qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 3; done
for d in $(xl list | awk '$1 ~ /^test-inst-/ {print $1}'); do echo "leftover domain $d"; xl destroy "$d"; done
[ -e /var/lib/qubes/qubes-test.xml ] && { echo "leftover qubes-test.xml removed"; rm -f /var/lib/qubes/qubes-test.xml; }
[ -e /etc/qubes/policy.d/10-test.policy ] && { echo "leftover 10-test.policy removed"; rm -f /etc/qubes/policy.d/10-test.policy; }
for lv in $(lvs --noheadings -o lv_name qubes_dom0 9>&- | awk '$1 ~ /^vm-test-inst-/'); do echo "leftover volume $lv"; lvremove -f "qubes_dom0/$lv" >/dev/null 9>&-; done
rm -rf /var/lib/qubes/appvms/test-inst-*
rpm -q qubes-split-ssh-dom0 >/dev/null 2>&1 && rpm -e qubes-split-ssh-dom0
rpm -q qubes-split-ssh-dom0 && echo "RESTORE FAILED" || echo "dom0 restored: qubes-split-ssh-dom0 not installed (as before)"
timeout 300 qvm-shutdown --wait $N $T 2>/dev/null
qvm-remove -f $N && echo "removed $N"
qvm-remove -f $T && echo "removed $T"
echo "host default_netvm: '$(qubes-prefs default_netvm)'"
qvm-ls --raw-list | grep -E '^(e2e-rv3ssh|test-inst)' || echo "no qube of this run left"
} > $W/logs/restore.log 2>&1
if grep -q "dom0 restored" $W/logs/restore.log && grep -q "no qube of this run left" $W/logs/restore.log && [ ! -e $CLASSXML ]; then
  swaplog "SWAP END restored stock: qubes-split-ssh-dom0 removed (not installed before), $CLASSXML removed; END: throwaway qubes $T and $N removed, LOCK released"
  prog "END restore ok"
else
  swaplog "NOTE restore incomplete, see $W/logs/restore.log; LOCK released"
  prog "END restore INCOMPLETE"
fi
