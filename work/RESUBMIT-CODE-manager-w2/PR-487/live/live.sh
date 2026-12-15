#!/bin/bash
# live.sh: three-arm live run of the QubesOS/qubes-manager#487 revision on a shared lab dom0
# (lane RESUBMIT-CODE-manager-w2). Run as root: flock -n /root/e2e/LOCK bash live.sh
set -u
D=/root/completion-20261212/RESUBMIT-CODE-manager-w2
U=/home/user/rcmw2; S=/home/user/rcmw2-shots
OFF=/root/completion-20261212/EXP-U14-VER-R2/official/qubes-manager-4.3.25-1.fc41.noarch.rpm
TEST=$D/qubes-manager-4.3.25-1.0.rcmw2.487c.fc41.noarch.rpm
HEADPKG=$D/qubes-manager-4.3.25-1.0.rcmw2.487head.fc41.noarch.rpm
P=/usr/lib/python3.13/site-packages/qubesmanager
VM=rcmw2-hvm
BOOT=$(cat /proc/sys/kernel/random/boot_id)
swaplog() { echo "$(date -u +%FT%TZ) RESUBMIT-CODE-manager-w2 $*" >> /root/e2e/SWAP.log; }
hashes() { for f in settings.py device_list.py; do echo "  $(sha256sum < $P/$f | cut -c1-16) $f"; done; }
hdr() { echo "## host: $(hostname) boot_id=$BOOT $(date -u +%FT%TZ)"; }
mkdir -p $D/logs $U $S; chown -R user:user $U $S; rm -f $S/REQ
OTHERS=$($D/u.sh wmctrl -l | awk '$2=="0" {print $1}')
{
hdr
cat /etc/qubes-release; uname -r; xl info | grep -E "xen_version"
rpm -q qubes-manager qubes-core-dom0 python3-qubesadmin
echo "\$ rpm -V qubes-manager"; rpm -V qubes-manager && echo "  (no differences)"
for r in $OFF $HEADPKG $TEST; do echo "\$ sha256sum $(basename $r)"; sha256sum $r | cut -d' ' -f1; echo "\$ rpm -K $(basename $r)"; rpm -K $r | sed 's/^.*: /  /'; done
echo "KSM in this dom0: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo 'not available')"
echo "code at start:"; hashes
qvm-check -q $VM 2>/dev/null || qvm-create --class StandaloneVM --label gray --property virt_mode=hvm --property kernel= --property netvm= $VM
qvm-ls --raw-data --fields NAME,STATE,CLASS,VIRT_MODE $VM
qvm-device pci list | grep "00_1f.3"
echo "## display before the run"; $D/u.sh xset q | sed -n '/DPMS (Display/,/DPMS is/p'
echo "## lab-only: windows of other sessions on workspace 1 moved to workspace 2 for the run, moved back at the end: $OTHERS"
for w in $OTHERS; do $D/u.sh wmctrl -i -r $w -t 1; done
$D/u.sh xset -dpms; $D/u.sh xset dpms force on
$D/u.sh wmctrl -l
} > $D/logs/setup.log 2>&1
swaplog "START swap qubes-manager 4.3.25-1 -> test builds 1.0.rcmw2.487head (v4.3.25-1 plus the qubes-manager#487 head 54f38f00) and 1.0.rcmw2.487c (v4.3.25-1 plus its revision), throwaway qube $VM; windows of other sessions on workspace 1 moved to workspace 2 during the run; stock restored at the end (boot_id $BOOT)"
bash $D/run-t02.sh stock1 strict-off strict-on replace devices-normal prohibit > $D/logs/1-official.log 2>&1
{ hdr; echo "\$ rpm -Uvh --oldpackage $(basename $HEADPKG)"; rpm -Uvh --oldpackage $HEADPKG 2>&1 | grep -v "^$" | tail -4; rpm -q qubes-manager; echo "code after the swap:"; hashes; } > $D/logs/install-pr-head.log 2>&1
bash $D/run-t02.sh head replace > $D/logs/2a-pr-head.log 2>&1
{ hdr; echo "\$ rpm -Uvh --oldpackage $(basename $TEST)"; rpm -Uvh --oldpackage $TEST 2>&1 | grep -v "^$" | tail -4; rpm -q qubes-manager; echo "code after the swap:"; hashes; } > $D/logs/install-test.log 2>&1
bash $D/run-t02.sh rev strict-off strict-on replace devices-normal prohibit > $D/logs/2-with-the-commit.log 2>&1
{ hdr; echo "\$ rpm -Uvh --oldpackage --replacepkgs $(basename $OFF)"; rpm -Uvh --oldpackage --replacepkgs $OFF 2>&1 | grep -v "^$" | tail -4; rpm -q qubes-manager; echo "\$ rpm -V qubes-manager"; rpm -V qubes-manager && echo "  (no differences)"; echo "code after the restore:"; hashes; } > $D/logs/restore.log 2>&1
bash $D/run-t02.sh stock2 strict-off strict-on replace devices-normal prohibit > $D/logs/3-official-again.log 2>&1
{ hdr
  python3 $U/asg.py clear; qvm-remove -f $VM 2>&1 | tail -2; qvm-check $VM 2>&1 | tail -1
  for w in $OTHERS; do $D/u.sh wmctrl -i -r $w -t 0; done
  $D/u.sh xset +dpms; $D/u.sh xset dpms 600 0 900
  echo "## display after the run"; $D/u.sh xset q | sed -n '/DPMS (Display/,/DPMS is/p'; $D/u.sh wmctrl -l
  rm -rf /home/user/pci-strict-proof
  rpm -q qubes-manager; rpm -V qubes-manager && echo "rpm -V qubes-manager clean"
} > $D/logs/teardown.log 2>&1
swaplog "END restored qubes-manager-4.3.25-1.fc41.noarch after the official, PR head, revision and official runs (rpm -V clean: $(rpm -V qubes-manager >/dev/null 2>&1 && echo yes || echo NO)), $VM removed, windows moved back to workspace 1, DPMS settings restored (boot_id $BOOT)"
echo LIVE-DONE >> $D/logs/teardown.log
