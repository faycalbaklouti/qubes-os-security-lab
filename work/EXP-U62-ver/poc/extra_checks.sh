#!/bin/bash
set -u
L=/root/e2e/EXP-U62-ver
V=/var/tmp/exp-u62-ver
SA=e2e-exp-u62-ver-sa
TM=e2e-exp-u62-ver-tm
echo "== extra checks $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"

echo "-- qvm-run --filter-escape-chars over pipes (the qubes-dom0-update path)"
payload='printf "A\033[31mB\033]0;T\007C\302\233D\377E\rF\bG\tH\n"'
qvm-run --quiet --filter-escape-chars --nogui --pass-io "$SA" "$payload" < /dev/null > "$L/logs/filter_escape.out" 2> "$L/logs/filter_escape.err"
echo "rc=$? stdout bytes:"; od -An -c "$L/logs/filter_escape.out"
qvm-run --quiet --filter-escape-chars --nogui --pass-io "$SA" "$payload >&2" < /dev/null > /dev/null 2> "$L/logs/filter_escape_stderr.err"
echo "stderr bytes:"; od -An -c "$L/logs/filter_escape_stderr.err"

echo "-- qubes.NotifyUpdates payloads from $SA (StandaloneVM, updateable)"
for p in "printf '1\n'" "printf 'abc\n'" "printf '1\033[31m\n'" "python3 -c 'print(\"9\"*4500)'" "printf '0\n'"; do
    qvm-run --nogui --pass-io -u root "$SA" "$p | /usr/lib/qubes/qrexec-client-vm dom0 qubes.NotifyUpdates" < /dev/null > /dev/null 2>&1
    rc=$?
    echo "payload [$p] rc=$rc features: $(qvm-features "$SA" | grep -E '^(updates-available|last-update)' | tr '\n' ' ')"
done

echo "-- tray handlers, installed 4.3.26 module"
env -u PYTHONPATH DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 python3 "$V/tray_check.py" "$TM" 2>&1 | grep -v -E 'Gtk-WARNING|^$'
echo "-- tray handlers, main module"
PYTHONPATH="$V/dlm-main:$V/admin-client-main" DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 python3 "$V/tray_check.py" "$TM" 2>&1 | grep -v -E 'Gtk-WARNING|^$'
echo "== extra checks done $(date -u +%FT%TZ)"
