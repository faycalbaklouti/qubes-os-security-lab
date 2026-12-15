#!/bin/bash
# R1: the Qubes updater GUI's dom0 sequence on 4.3, run as user like the GUI, with the revision installed
W=/root/completion-20261212/R1
U=/var/lib/qubes/updates
QLOG=/var/log/qubes/qrexec.$(qubes-prefs updatevm).log
n0=$(wc -l < "$QLOG")
echo "=== [revision] updater GUI sequence: $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "nested Qubes OS 4.3.2 lab (QEMU/KVM), KSM on at L0"
rpm -q qubes-core-dom0-linux qubes-desktop-linux-manager qubes-core-admin-client
echo "UpdateVM download script stand-in mounted: $(qvm-run -q -u root -p sys-firewall 'mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh && echo yes || echo no')"
watch_keyring() {
    local d seen=0
    while kill -0 "$1" 2>/dev/null; do
        if [ -e "$U/keyring.asc" ] && [ "$seen" = 0 ]; then
            seen=1; d=$(mktemp -d)
            if cp "$U/keyring.asc" "$d/k.asc" 2>/dev/null; then
                rpmkeys --dbpath "$d/db" --import "$d/k.asc"
                echo "  keyring.asc seen during the run, keys:"
                rpm --dbpath "$d/db" -qa gpg-pubkey --qf '    %{VERSION}  %{SUMMARY}\n' | sort
            fi
            rm -rf "$d"
        fi
        sleep 0.1
    done
    [ "$seen" = 0 ] && echo "  keyring.asc seen during the run: no"
}
echo; echo '$ sudo -u user sudo qubes-dom0-update --refresh --check-only'
sudo -u user sudo qubes-dom0-update --refresh --check-only > $W/out-gui1 2>&1 &
p=$!; watch_keyring $p; wait $p; rc=$?
grep -v '^[[:space:]]*$' $W/out-gui1 | tail -n 12 | sed 's/^/    | /'; echo "  exit: $rc"
echo; echo '$ sudo -u user qubes-vm-update --show-output --just-print-progress --force-update --targets dom0'
sudo -u user qubes-vm-update --show-output --just-print-progress --force-update --targets dom0 > $W/out-gui2 2>&1 &
p=$!; watch_keyring $p; wait $p; rc=$?
grep -v '^[[:space:]]*$' $W/out-gui2 | tail -n 40 | sed 's/^/    | /'; echo "  exit: $rc"
echo "  $U/keyring.asc after: $([ -e $U/keyring.asc ] && echo present || echo absent)"
echo "  $U/rpm: $(ls $U/rpm 2>/dev/null | tr '\n' ' ')"
echo "  qrexec log lines since start:"
tail -n +"$((n0 + 1))" "$QLOG" | grep -vE 'notifcation daemon|notification-proxy-server|RUST_BACKTRACE|^$' | sed 's/^/    | /'
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
echo "=== [revision] updater GUI sequence done $(date -u +%FT%TZ)"
