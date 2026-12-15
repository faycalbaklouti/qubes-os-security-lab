#!/bin/bash
# EXP-U23 events/stats probe, run as root in the lab u23 dom0 after the property run.
# What does a scoped admin.Events / admin.vm.Stats listener (sys-audio, sys-gui 'ro') receive while dom0
# changes qubes outside its scope and global settings?
set -u
D=/root/completion-20261212/EXP-U23
cd $D || exit 1
exec > >(tee -a $D/events-probe.log) 2>&1
echo "=== events probe start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
SEC=$(cat secret.txt)
VAULT_LABEL=$(qvm-prefs vault label)
for src in sys-audio sys-gui; do
  qvm-run -p $src 'rm -f /home/user/u23/ev-*; cd /home/user/u23; for t in dom0 e2e-u23-in1; do setsid nohup timeout 600 qrexec-client-vm $t admin.Events </dev/null >ev-$t.bin 2>ev-$t.err & done; setsid nohup timeout 600 qrexec-client-vm dom0 admin.vm.Stats </dev/null >ev-stats.bin 2>ev-stats.err & sleep 2; ls -la' </dev/null
done
sleep 5
act() { echo "+ $(date -u +%T) $*"; "$@" </dev/null; sleep 1; }
echo "=== dom0 activity on out-of-scope qubes (vault, e2e-u23-out1, e2e-u23-out-dvm) and global settings"
act qvm-features vault u23-act "ACT$SEC"
act qvm-features -D vault u23-act
act qvm-tags vault add "u23act-$SEC"
act qvm-tags vault del "u23act-$SEC"
act qvm-prefs vault kernelopts "u23kopt2=ACT$SEC"
act qvm-prefs vault label blue
act qvm-prefs vault label "$VAULT_LABEL"
act qvm-firewall vault add drop "dsthost=act$SEC.example"
act qvm-notes vault --set "ACTNOTE$SEC"
act qvm-shutdown --wait e2e-u23-out1
act qvm-start e2e-u23-out1
act qvm-start vault
act qvm-run -p vault "echo ran-in-vault"
act qvm-shutdown --wait vault
act qvm-run -p --dispvm=e2e-u23-out-dvm "echo ran-in-disposable"
act qubes-prefs default_dispvm e2e-u23-out-dvm
act qubes-prefs -D default_dispvm
echo "=== in-scope qube pointed at an out-of-scope network qube (expected to be visible: it is the in-scope qube's own setting)"
act qvm-prefs e2e-u23-in1 netvm e2e-u23-out-net
act qvm-prefs -D e2e-u23-in1 netvm
sleep 8
echo "=== stop the listeners and collect"
for src in sys-audio sys-gui; do
  qvm-run -p $src 'pkill -f "qrexec-client-vm .*admin" ; sleep 1; ls -la /home/user/u23/' </dev/null
  for f in ev-dom0 ev-e2e-u23-in1 ev-stats; do
    qvm-run -p $src "cat /home/user/u23/$f.bin" </dev/null > $D/events-$src-$f.bin
    qvm-run -p $src "cat /home/user/u23/$f.err" </dev/null > $D/events-$src-$f.err
  done
done
echo "=== restore the out-of-scope qubes' probe changes"
qvm-prefs vault kernelopts "u23kopt=vaultKOPT$SEC"
qvm-notes vault --set "vaultNOTE$SEC"
qvm-firewall vault del --rule-no 0 2>/dev/null; qvm-firewall vault list
python3 $D/scan_events.py | tee $D/events-scan.txt
echo "=== events probe end $(date -u +%FT%TZ)"
