#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
T=openbsd-8

say "environment"
run cat /proc/sys/kernel/random/boot_id
run date -u
run qvm-prefs $T qrexec_timeout
run qvm-features $T updates-available

say "start the template; base patches before the update"
T0=$(date +%s); run qvm-start $T; echo "start took $(( $(date +%s) - T0 )) s"
qvm-check -q --running $T || { echo "ABORT: the template did not start"; echo "D-RESULT abort-start"; exit 1; }
run qvm-run -p -u root $T 'echo "installed patches: $(syspatch -l | wc -l)"; ls -l /usr/lib/libz.so.7.2 /usr/lib/libssl.so.60.2 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg; sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg'

say "the template's own check, run once by hand (it does not start by itself, see the note on the update check)"
run qvm-run -p -u root $T '/usr/local/libexec/qubes/upgrades-status-notify started-by-init; echo "notify rc=$?"; grep qubes-update-check /var/log/messages | tail -1'
run qvm-features $T updates-available

say "the update, through the template's own update service (what dom0's updater runs)"
T0=$(date +%s)
echo "\$ qvm-run -p -u root $T /etc/qubes-rpc/qubes.InstallUpdatesGUI"
qvm-run -p -u root $T /etc/qubes-rpc/qubes.InstallUpdatesGUI < /dev/null 2>&1 | cut -c1-240
echo "[rc=${PIPESTATUS[0]}] elapsed $(( $(date +%s) - T0 )) s"

say "base patches after the update"
run qvm-run -p -u root $T 'syspatch -l | tr "\n" " "; echo; echo "installed patches: $(syspatch -l | wc -l)"; . /usr/local/libexec/qubes/qubes-update-env; echo "still missing: $(syspatch -c | tr "\n" " ")"'
run qvm-run -p -u root $T 'ls -l /usr/lib/libz.so.7.2 /usr/lib/libssl.so.60.2 /usr/X11R6/lib/libX11.so.19.0 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg; sha256 /usr/lib/libz.so.7.2 /usr/X11R6/lib/libXpm.so.10.0 /usr/X11R6/bin/Xorg; ls -l /usr/local/libexec/qubes/qubes-img-rgba /bsd*; cat /var/db/qubes/kernel-errata 2>/dev/null; sysctl -n kern.version | head -1'
run qvm-run -p -u root $T 'tail -n 30 /var/log/qubes/qubes-update/update-agent.log'
run qvm-features $T updates-available
run qvm-shutdown --wait --timeout 240 $T
echo "D-RESULT done"
