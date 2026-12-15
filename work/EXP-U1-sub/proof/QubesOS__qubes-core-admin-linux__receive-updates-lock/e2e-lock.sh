#!/bin/bash
# Live check of the qubes-receive-updates lock on a Qubes OS 4.3.2 dom0.
# The UpdateVM makes unsolicited qubes.ReceiveUpdates calls, as a compromised UpdateVM could.
# /var/tmp is a 64 MiB tmpfs during the parallel test, so qfile-dom0-unpacker's 90% limit is 57.6 MiB.
set -uo pipefail
W=/root/e2e/exp-u1-sub-lock
F=/usr/libexec/qubes/qubes-receive-updates
UPDATEVM="$(qubes-prefs updatevm)"
Y=https://yum.qubes-os.org
exec 9>/root/e2e/LOCK
echo "[*] waiting for /root/e2e/LOCK"
flock -w 7200 9 || { echo "lock timeout"; exit 1; }

restore() {
    set +e
    echo "=== restore stock"
    mountpoint -q /var/tmp && { fuser -km /var/tmp >/dev/null 2>&1; sleep 1; umount /var/tmp || umount -l /var/tmp; }
    if ! cmp -s "$F" "$W/stock"; then
        cp -p "$W/stock" "$F"
        echo "$(date -u +%FT%TZ) EXP-U1-sub REVERT $F (qubes-core-dom0-linux-4.3.26-1)" >> /root/e2e/SWAP.log
    fi
    qvm-run -q -u root "$UPDATEVM" 'mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh && umount /usr/lib/qubes/qubes-download-dom0-updates.sh; pkill -f /tmp/exp-u1-sub-lock/sender.py; rm -rf /tmp/exp-u1-sub-lock'
    rm -rf /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata /var/lib/qubes/updates/errors
    mkdir -p /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    chown user:qubes /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    chmod 0775 /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
    rm -rf "$W"
}
trap restore EXIT

parallel_calls() {  # $1 = label
    local n0; n0=$(wc -l < /var/log/qubes/qrexec.$UPDATEVM.log)
    qvm-run -q --pass-io "$UPDATEVM" "
        for i in 1 2 3 4; do
            /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/bin/python3 /tmp/exp-u1-sub-lock/sender.py pkg\$i.rpm 16 8 1.8 2>/dev/null &
            sleep 0.4
        done
        wait" &
    local bg=$!
    sleep 4.5
    echo "[$1] unpackers running in dom0 (4 calls, 16 MiB each, held open 8 s):"
    pgrep -a qfile-dom0-unpa | sed 's/^/  /'
    echo "[$1] df -h /var/tmp:"; df -h /var/tmp | sed 's/^/  /'
    dd if=/dev/zero of=/var/tmp/dom0-write-probe bs=4096 count=1 status=none 2>&1 | sed 's/^/  /'
    echo "[$1] 4 KiB write to /var/tmp by dom0: exit ${PIPESTATUS[0]}"
    rm -f /var/tmp/dom0-write-probe
    wait "$bg"
    echo "[$1] dom0 /var/log/qubes/qrexec.$UPDATEVM.log (new lines, notification noise removed):"
    tail -n +"$((n0 + 1))" /var/log/qubes/qrexec.$UPDATEVM.log | grep -v 'notifcation daemon\|^$' | sed 's/^/  /'
}
normal_update() {
    qvm-run -q "$UPDATEVM" "echo /tmp/exp-u1-sub-lock/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm > /tmp/exp-u1-sub-lock/target"
    /usr/bin/qubes-dom0-update --clean --downloadonly -y 2>&1 | tail -n 3
    echo "qubes-dom0-update exit: ${PIPESTATUS[0]}"
    ls /var/lib/qubes/updates/rpm/ | sed 's/^/  received: /'
}

echo "=== environment"
echo "hostname: $(hostname)  boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
cat /etc/qubes-release; echo "updatevm: $UPDATEVM"
rpm -q qubes-core-dom0-linux; df -h / | tail -1
grep -n 'qubes.ReceiveUpdates' /etc/qubes/policy.d/*.policy
mkdir -p "$W"; cp -p "$F" "$W/stock"; sha256sum "$F"

qvm-run -q -u root "$UPDATEVM" 'mkdir -p /tmp/exp-u1-sub-lock && chmod 777 /tmp/exp-u1-sub-lock'
qvm-run -q --pass-io "$UPDATEVM" 'cat > /tmp/exp-u1-sub-lock/sender.py' < "$W/../exp-u1-sub-sender.py"
qvm-run -q --pass-io "$UPDATEVM" "cd /tmp/exp-u1-sub-lock && curl -fsSO $Y/r4.3/current/host/fc41/rpm/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm && ls -l"
qvm-run -q -u root --pass-io "$UPDATEVM" 'cat > /tmp/exp-u1-sub-lock/send.sh && chmod 755 /tmp/exp-u1-sub-lock/send.sh && mount --bind /tmp/exp-u1-sub-lock/send.sh /usr/lib/qubes/qubes-download-dom0-updates.sh' <<'EOF'
#!/bin/sh
exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent "$(cat /tmp/exp-u1-sub-lock/target)"
EOF

mount -t tmpfs -o size=64m,mode=1777 tmpfs /var/tmp
echo; echo "=== BEFORE: stock qubes-receive-updates (qubes-core-dom0-linux 4.3.26)"
parallel_calls before
umount /var/tmp

echo; echo "=== AFTER: patched qubes-receive-updates installed over the package's copy"
echo "$(date -u +%FT%TZ) EXP-U1-sub SWAP $F (lock patch)" >> /root/e2e/SWAP.log
install -m 755 "$W/../exp-u1-sub-patched" "$F"
diff -u "$W/stock" "$F"
mount -t tmpfs -o size=64m,mode=1777 tmpfs /var/tmp
parallel_calls after
umount /var/tmp

echo; echo "=== REGRESSION: two normal qubes-dom0-update --downloadonly runs in a row, patched"
normal_update
normal_update
echo "--- a call started while a normal update transfer holds the lock is refused"
qvm-run -q --pass-io "$UPDATEVM" "/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/bin/python3 /tmp/exp-u1-sub-lock/sender.py a.rpm 1 6 >/dev/null 2>&1" &
sleep 2
qvm-run -q --pass-io "$UPDATEVM" "/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/bin/python3 /tmp/exp-u1-sub-lock/sender.py b.rpm 1 0 2>&1; echo second call exit: \$?"
wait
tail -n 3 /var/log/qubes/qrexec.$UPDATEVM.log | grep -v 'notifcation daemon'
