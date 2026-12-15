#!/bin/bash
set -u
L=/root/completion-20261212/exp-u66-ver
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run xl info free_memory
run qubes-prefs check_updates_vm
run qvm-features openbsd-8

say "qrexec feature after install (finder item U66-06: dropped on slow hosts)"
if qvm-features openbsd-8 qrexec >/dev/null 2>&1; then echo "qrexec feature present: $(qvm-features openbsd-8 qrexec)"; else echo "qrexec feature ABSENT after install"; run qvm-features openbsd-8 qrexec 1; fi

say "test-only prefs on our own template (memory for X in a nested lab, start timeout)"
run qvm-prefs openbsd-8 memory 1024
run qvm-prefs openbsd-8 maxmem 1024
run qvm-prefs openbsd-8 qrexec_timeout 3600
T0=$(date +%s)
run qvm-start openbsd-8
echo "openbsd-8 start took $(( $(date +%s) - T0 )) s"

say "inside the template, as root"
cat > guest-L2.sh <<'G'
i=0; while [ ! -f /var/run/qubes/qubes-late.done ] && [ $i -lt 180 ]; do sleep 1; i=$((i+1)); done
echo "late.done after ${i}s: $(cat /var/run/qubes/qubes-late.done 2>/dev/null || echo MISSING)"
uname -a
pkg_info -q | grep "^qubes-"
echo "== qubesdb vm type: $(/usr/local/bin/qubesdb-read /qubes-vm-type)"
echo "== syspatch -l (installed OpenBSD patches)"
syspatch -l; echo "syspatch_l_rc=$?"
ls -la /var/syspatch
echo "== update check: qubesdb key and process"
/usr/local/bin/qubesdb-read /qubes-service/qubes-update-check; echo "qdb_rc=$?"
pgrep -lf qubes-update-check-loop; echo "pgrep_rc=$?"
grep -i "update_check" /var/log/qubes/qubes-late.log
echo "== /etc/qubes-root-trim"
ls -la /etc/qubes-root-trim 2>&1
echo "== SSH host keys in the template's /etc (made at the template's first boot)"
ls -la /etc/ssh
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
echo "== listening sockets"
netstat -ln -f inet; netstat -ln -f inet6
echo "== pf rules"
pfctl -sr 2>&1
echo "== syspatch -c (patches available and not installed), login shell so /etc/profile sets the updates proxy"
timeout 300 su -l root -c "syspatch -c" 2>&1; echo "syspatch_c_rc=$?"
echo "GUEST-L2-END"
G
echo "\$ qvm-run -p -u root openbsd-8 'sh -s' < guest-L2.sh"
qvm-run -p -u root openbsd-8 'sh -s' < guest-L2.sh 2>&1; echo "[rc=$?]"

say "dom0 view after the template ran: no update notice expected"
run qvm-features openbsd-8 updates-available
run qvm-shutdown --wait openbsd-8
echo "L2-DONE"
