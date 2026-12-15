#!/bin/bash
# Live check of the patched qubes-release RPM on a Qubes OS 4.3.2 dom0, with the RPM's own %posttrans unit.
# The UpdateVM plays a compromised UpdateVM: its download script is replaced by one that sends a chosen RPM.
set -uo pipefail
W=/root/e2e/exp-u1-sub
UPDATEVM="$(qubes-prefs updatevm)"
Y=https://yum.qubes-os.org
exec 9>/root/e2e/LOCK
echo "[*] waiting for /root/e2e/LOCK"
flock -w 7200 9 || { echo "lock timeout"; exit 1; }

keys() { rpm -qa gpg-pubkey --qf '  %{VERSION}  %{SUMMARY}\n' | sort; }
run_posttrans_now() {
    # start the transient unit that the RPM's %posttrans scheduled, instead of waiting 5 minutes
    local t
    t=$(systemctl list-units --all --no-legend 'run-*.timer' | awk '{print $1}' | while read -r u; do
          systemctl cat "${u%.timer}.service" 2>/dev/null | grep -q 'rpm -q' && echo "${u%.timer}"; done | tail -1)
    echo "posttrans unit: ${t:-none}"
    systemctl show -p ExecStart --value "$t.service" | sed 's/^/  ExecStart: /' | cut -c1-400
    systemctl start --wait "$t.service"; echo "unit exit: $?"
    systemctl stop "$t.timer"
}
stop_stock_timers() {
    for u in $(systemctl list-units --all --no-legend 'run-*.timer' | awk '{print $1}'); do
        systemctl cat "${u%.timer}.service" 2>/dev/null | grep -q 'rpm -e' && systemctl stop "$u" && echo "stopped $u"
    done
}
send_and_update() {  # $1 = rpm file name inside the UpdateVM
    qvm-run -q "$UPDATEVM" "echo /tmp/exp-u1-sub/$1 > /tmp/exp-u1-sub/target"
    /usr/bin/qubes-dom0-update --clean --downloadonly -y 2>&1 | tail -n 12
    echo "qubes-dom0-update exit: ${PIPESTATUS[0]}"
    ls /var/lib/qubes/updates/rpm/ 2>/dev/null | sed 's/^/  received: /'
    [ -s /var/lib/qubes/updates/errors ] && sed 's/^/  errors: /' /var/lib/qubes/updates/errors
}
restore() {
    set +e
    echo "=== restore stock"
    rpm -e qubes-repo-devel 2>/dev/null
    if [ "$(rpm -q qubes-release)" != qubes-release-4.3-6.fc41.noarch ]; then
        rpm -Uvh --oldpackage "$W/stock/qubes-release-4.3-6.fc41.noarch.rpm" "$W/stock/qubes-release-notes-4.3-6.fc41.noarch.rpm" >/dev/null
        echo "$(date -u +%FT%TZ) EXP-U1-sub REVERT qubes-release-4.3-6.fc41" >> /root/e2e/SWAP.log
    fi
    stop_stock_timers
    rpm --import /etc/pki/rpm-gpg/*   # lab baseline = fresh-install key set
    qvm-run -q -u root "$UPDATEVM" 'mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh && umount /usr/lib/qubes/qubes-download-dom0-updates.sh; rm -rf /tmp/exp-u1-sub'
    rm -rf /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata /var/lib/qubes/updates/errors
    mkdir -p /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    chown user:qubes /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    chmod 0775 /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    rpm -V qubes-release qubes-release-notes && echo "rpm -V qubes-release: clean"
    rpm -q qubes-release qubes-release-notes; keys
    rm -rf "$W"
}
trap restore EXIT

echo "=== environment"
echo "hostname: $(hostname)  boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
cat /etc/qubes-release; echo "updatevm: $UPDATEVM"
rpm -q qubes-release qubes-core-dom0-linux qubes-rpm-oxide rpm dnf5
echo "dom0 rpmdb keys before (fresh-install set):"; keys

echo "=== UpdateVM ($UPDATEVM): fetch one devel build and its R4.3 counterpart from yum.qubes-os.org"
qvm-run -q -u root "$UPDATEVM" 'mkdir -p /tmp/exp-u1-sub && chmod 777 /tmp/exp-u1-sub'
qvm-run -q --pass-io "$UPDATEVM" "cd /tmp/exp-u1-sub && curl -fsSO $Y/devel/current-testing/host/fc41/rpm/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm && curl -fsSO $Y/r4.3/current/host/fc41/rpm/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm && curl -fsSO $Y/r4.3/current/host/fc41/rpm/qubes-release-4.3-6.fc41.noarch.rpm && curl -fsSO $Y/r4.3/current/host/fc41/rpm/qubes-release-notes-4.3-6.fc41.noarch.rpm && ls -l"
mkdir -p "$W/stock"
for f in qubes-release-4.3-6.fc41.noarch.rpm qubes-release-notes-4.3-6.fc41.noarch.rpm; do
    qvm-run -q --pass-io "$UPDATEVM" "cat /tmp/exp-u1-sub/$f" > "$W/stock/$f"
done
rpmkeys -K "$W"/stock/*.rpm
qvm-run -q -u root --pass-io "$UPDATEVM" 'cat > /tmp/exp-u1-sub/send.sh && chmod 755 /tmp/exp-u1-sub/send.sh && mount --bind /tmp/exp-u1-sub/send.sh /usr/lib/qubes/qubes-download-dom0-updates.sh' <<'EOF'
#!/bin/sh
# stands in for a compromised UpdateVM: send the chosen signed RPM instead of running dnf
exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent "$(cat /tmp/exp-u1-sub/target)"
EOF

echo; echo "=== BEFORE: stock qubes-release-4.3-6, UpdateVM sends the devel build"
send_and_update qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
rpm -K /var/lib/qubes/updates/rpm/*.rpm 2>/dev/null
rpm -qp --qf '  signed by key: %{RSAHEADER:pgpsig}\n' /var/lib/qubes/updates/rpm/*.rpm 2>/dev/null

echo; echo "=== AFTER: install patched qubes-release-4.3-6.1 (built from release4.3 + patch)"
echo "$(date -u +%FT%TZ) EXP-U1-sub SWAP qubes-release-4.3-6.1.fc41" >> /root/e2e/SWAP.log
rpm -Uvh "$W"/patched/qubes-release-4.3-6.1.fc41.noarch.rpm "$W"/patched/qubes-release-notes-4.3-6.1.fc41.noarch.rpm
run_posttrans_now
echo "/etc/pki/rpm-gpg:"; ls /etc/pki/rpm-gpg | sed 's/^/  /'
echo "dom0 rpmdb keys after:"; keys
echo "--- UpdateVM sends the devel build again"
send_and_update qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
echo "--- regression: UpdateVM sends the normal R4.3 build"
send_and_update qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm

echo; echo "=== OPT-IN: qubes-repo-devel installed (dummy package of that name), patched qubes-release reinstalled from the fresh-install key set"
rpm -Uvh --oldpackage "$W/stock/qubes-release-4.3-6.fc41.noarch.rpm" "$W/stock/qubes-release-notes-4.3-6.fc41.noarch.rpm" >/dev/null
stop_stock_timers
rpm --import /etc/pki/rpm-gpg/*
rpm -ivh "$W"/patched/qubes-repo-devel-0-0.test.noarch.rpm
rpm -Uvh "$W"/patched/qubes-release-4.3-6.1.fc41.noarch.rpm "$W"/patched/qubes-release-notes-4.3-6.1.fc41.noarch.rpm
run_posttrans_now
echo "dom0 rpmdb keys with qubes-repo-devel installed:"; keys
