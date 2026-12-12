#!/bin/bash
# dom0 (bare-metal host 2) driver for GX-privcmd-fix2. Usage: run.sh <stock|patched> <mode...>
# The qube loads /etc/gxpriv/xen-privcmd.ko instead of the in-tree xen_privcmd at boot
# (modprobe.d "install" rule), so every privcmd user in the qube (qubesdb, qrexec, gui agent,
# xl devd) runs on the module under test.
set -u
VM=e2e-gxpriv2-sa
D=/root/e2e/GX-privcmd-fix2
V=$1; shift
OUT=$D/logs/$V-$(echo "$*" | tr ' ' '+').log
mkdir -p $D/logs
DM=$OUT.dmesg; : > $DM
exec > >(tee $OUT) 2>&1
declare -A BID=([stock]=8827ba26cebc8c1ec40394bb027b0ead21aaa16e [patched]=52913be16c824a314496207d882a76c4ce57af75)
R() { timeout 60 qvm-run -q --pass-io --no-gui -u root $VM "$@"; }
echo "=== HOST date_utc=$(date -u +%FT%TZ) hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) ksm_pages_shared=$(cat /sys/kernel/mm/ksm/pages_shared) xen=$(xl info | awk '/xen_version/{print $3}') $(rpm -q xen-hypervisor qubes-core-dom0 | tr '\n' ' ')"
qvm-shutdown --wait --timeout 60 $VM 2>/dev/null
qvm-start $VM || exit 3
R 'mkdir -p /etc/gxpriv'
for f in test_privcmd_pvh mod-$V/xen-privcmd.ko; do R "cat > /etc/gxpriv/$(basename $f)" < $D/$f; done
R 'chmod +x /etc/gxpriv/test_privcmd_pvh; chcon -t modules_object_t /etc/gxpriv/xen-privcmd.ko; echo "install xen_privcmd /usr/sbin/insmod /etc/gxpriv/xen-privcmd.ko unrestricted=1" > /etc/modprobe.d/gxpriv.conf; sync'
qvm-shutdown --wait --timeout 60 $VM
qvm-start $VM || exit 3
echo "=== GUEST $(R 'uname -r; cat /sys/hypervisor/guest_type' | tr '\n' ' ')"
echo "=== GUEST cmdline: $(R 'cat /proc/cmdline')"
echo "=== module under test ($V): $(R 'sha256sum /etc/gxpriv/xen-privcmd.ko; cat /etc/modprobe.d/gxpriv.conf')"
LB=$(R 'od -An -tx1 -v /sys/module/xen_privcmd/notes/.note.gnu.build-id | tr -d " \n"')
echo "loaded xen_privcmd build-id note: $LB"
case "$LB" in *${BID[$V]}) echo "LOADED MODULE = $V build (build-id ${BID[$V]})";; *) echo "LOADED MODULE MISMATCH, abort"; R 'journalctl -b --no-pager | grep -i privcmd'; exit 4;; esac
R 'lsmod | grep ^xen_privcmd; cat /proc/sys/kernel/tainted; sysctl -w kernel.panic_on_oops=0'
R 'dmesg' > $OUT.boot-dmesg
echo "boot dmesg bug/warn/oops/slub lines: $(grep -cE "BUG|WARNING|Oops|Call Trace|general protection fault|Redzone|Poison overwritten|Object padding|corrupt" $OUT.boot-dmesg)"
R 'dmesg -c > /dev/null'
for m in "$@"; do
  echo "=== EXEC /etc/gxpriv/test_privcmd_pvh $m"
  R "/etc/gxpriv/test_privcmd_pvh $m; echo test_exit=\$?"
  echo "qvm-run exit=$?"
  sleep 1
  echo "--- dmesg after $m:"
  R 'dmesg -c' | tee -a $DM || { echo "qvm-run failed; console log tail:"; tail -n 60 /var/log/xen/console/guest-$VM.log | tee -a $DM; }
done
echo "=== DMESG CHECK (test window)"
echo "bug/warn/oops/slub lines: $(grep -cE "BUG|WARNING|Oops|Call Trace|general protection fault|Redzone|Poison overwritten|Object padding|corrupt" $DM)"
echo "=== REGRESSION: qrexec + qubesdb + agents on the module under test"
timeout 30 qvm-run -q --pass-io --no-gui -u user $VM 'echo qrexec-user-ok; id -un; qubesdb-read /name' ; echo "rc=$?"
timeout 30 qvm-run -q --pass-io --no-gui -u root $VM 'echo qrexec-root-ok; systemctl is-active qubes-db qubes-qrexec-agent qubes-gui-agent xendriverdomain; for p in qubesdb-daemon qrexec-agent qubes-gui xl; do echo "$p privcmd fds: $(for q in $(pgrep -x $p); do ls -l /proc/$q/fd; done 2>/dev/null | grep -c privcmd)"; done; lsmod | grep ^xen_privcmd'; echo "rc=$?"
echo "x" | timeout 30 qvm-run -q --pass-io --no-gui -u user $VM 'cat; echo stdin-roundtrip-ok'
R 'rm -f /etc/modprobe.d/gxpriv.conf; sync'
qvm-shutdown --wait --timeout 60 $VM
echo "=== DONE $(date -u +%FT%TZ)"
