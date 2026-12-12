#!/bin/bash
# Lane UNBLOCK-VNC: apply the 1-line upstream diff to the installed script in the throwaway template e2e-vnc-tpl
set -u
T=e2e-vnc-tpl; G=e2e-vnc-gui; P=/root/e2e/unblock-vnc
say() { echo; echo "### [prep-patched] $* ($(date -u +%FT%TZ))"; }
say "dom0 $(hostname): boot_id $(cat /proc/sys/kernel/random/boot_id)"
say "shut down $G, start the throwaway template $T"
qvm-shutdown --wait "$G"
qvm-start "$T"
qvm-run -q -p -u root "$T" 'cat > /root/x11vnc-localhost.diff' < "$P/x11vnc-localhost.diff"
say "$T: apply the upstream diff to /usr/bin/qubes-run-x11vnc (package qubes-gui-vnc)"
qvm-run -q -p -u root "$T" 'bash -s' < "$P/tpl-apply.sh"
rc=$?
echo "template step exit code: $rc"
say "shut down $T"
qvm-shutdown --wait "$T"
qvm-ls --raw-data --fields NAME,STATE | grep e2e-vnc
exit $rc
