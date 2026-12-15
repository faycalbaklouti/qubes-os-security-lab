#!/bin/bash
# R1: the 4.3 updater GUI's dom0 calls with a real update available, revision installed
W=/root/completion-20261212/R1
U=/var/lib/qubes/updates
QLOG=/var/log/qubes/qrexec.$(qubes-prefs updatevm).log
n0=$(wc -l < "$QLOG")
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
run() {  # $1 = output tag, rest = command
    local tag=$1 p rc; shift
    echo; echo "\$ $*"
    "$@" > $W/out-$tag 2>&1 &
    p=$!; watch_keyring $p; wait $p; rc=$?
    grep -v '^[[:space:]]*$' $W/out-$tag | tail -n 25 | sed 's/^/    | /'
    echo "  exit: $rc"
    echo "  $U/keyring.asc after: $([ -e $U/keyring.asc ] && echo present || echo absent)"
}
echo "=== [revision] updater GUI dom0 calls with an update available: $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "nested Qubes OS 4.3.2 lab (QEMU/KVM), KSM on at L0"
rpm -q qubes-core-dom0-linux tzdata
echo "UpdateVM download script stand-in mounted: $(qvm-run -q -u root -p sys-firewall 'mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh && echo yes || echo no')"
echo "--- make an update available: downgrade tzdata through qubes-dom0-update"
run down qubes-dom0-update --action=downgrade -y tzdata
rpm -q tzdata
echo "--- the GUI's calls (progress_page.py: --refresh --check-only, then -y if it returned 100), as user"
run check sudo -u user sudo qubes-dom0-update --refresh --check-only
run upd sudo -u user sudo qubes-dom0-update -y
rpm -q tzdata
echo "  qrexec log lines since start:"
tail -n +"$((n0 + 1))" "$QLOG" | grep -vE 'notifcation daemon|notification-proxy-server|RUST_BACKTRACE|^$' | sed 's/^/    | /'
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
echo "=== [revision] updater GUI dom0 calls done $(date -u +%FT%TZ)"
