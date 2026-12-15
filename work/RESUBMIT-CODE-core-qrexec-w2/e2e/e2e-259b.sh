#!/bin/bash
# Follow-up for QubesOS/qubes-core-qrexec#259 on bare-metal Qubes OS 4.3.2: process tree and blocked signals of a root service call, 4.3.15 agent and #259 agent.
set -u
D=/root/e2e/rcqw2; LOG=$D/logs; mkdir -p $LOG
LANE=RESUBMIT-CODE-core-qrexec-w2
BOOT=$(cat /proc/sys/kernel/random/boot_id)
P=e2e-rcqw2
exec > >(tee -a $LOG/run-259b.log) 2>&1
note() { echo "$(date -u +%FT%TZ) $LANE $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }
echo "== $(date -u +%FT%TZ) $(hostname) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') boot_id $BOOT KSM run=$(cat /sys/kernel/mm/ksm/run)"
note "NOTE START: throwaway qubes $P-s, $P-p (AppVMs of fedora-44-xfce and of its clone $P-t259 with the qubes-core-qrexec#259 revision's qube packages) for a signal-mask check of a root service call; no dom0 change"
for v in $P-s $P-p $P-t259; do qvm-check -q "$v" 2>/dev/null && qvm-remove -f "$v"; done
qvm-clone -q fedora-44-xfce $P-t259 && qvm-start -q $P-t259
for r in $D/rpms/259vm/*.rpm; do qvm-run -q -u root --pass-io $P-t259 "cat > /tmp/$(basename "$r")" < "$r"; done
qvm-run -q -u root --pass-io $P-t259 'rpm -Uvh /tmp/qubes-core-qrexec*.rpm > /dev/null 2>&1; rpm -q qubes-core-qrexec-vm'
qvm-shutdown -q --wait $P-t259
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= $P-s
qvm-create -q -C AppVM -t $P-t259 -l red --prop netvm= $P-p
for v in $P-s $P-p; do
  qvm-start -q $v
  printf '%s\n' '#!/bin/sh' 'sleep 1' 'ps -o pid=,ppid=,blocked=,comm= -p "$(pgrep -d, -f "qrexec-agent|logger|rcqw2.Tree")"' 'echo to-the-logger >&2' | qvm-run -q -u root --pass-io $v 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/rcqw2.Tree && chmod +x /usr/local/etc/qubes-rpc/rcqw2.Tree'
  echo "-- $v: $(qvm-run -q -u root --pass-io $v 'rpm -q qubes-core-qrexec-vm')"
  echo "   pid ppid blocked(hex) command, during a root service call from dom0 (SIGTERM is 0x4000, SIGCHLD 0x10000)"
  timeout 60 qrexec-client -d $v "root:QUBESRPC rcqw2.Tree dom0" < /dev/null 2> /dev/null | sed 's/^/   /'
  echo "   logger output in the qube's journal: $(qvm-run -q -u root --pass-io $v 'journalctl -q -t rcqw2.Tree-dom0 --since -2min -o cat | tail -n 1')"
done
for v in $P-s $P-p $P-t259; do qvm-kill $v > /dev/null 2>&1; qvm-remove -f $v; done
echo "== cleanup: qubes left: $(qvm-ls --raw-list | grep -c "^$P-")"
note "NOTE END: $P-s, $P-p and $P-t259 removed; no dom0 change"
echo "== done $(date -u +%FT%TZ)"
