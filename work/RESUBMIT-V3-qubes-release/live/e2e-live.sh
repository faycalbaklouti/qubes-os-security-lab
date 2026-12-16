#!/bin/bash
# Live check of the qubes-release revision in a Qubes OS 4.3.2 dom0, waiting for the real %posttrans timers.
# The UpdateVM plays a compromised UpdateVM: its download script is replaced by one that sends a chosen RPM.
# Inputs, copied to $W before the run: rev/ (CI build of release4.3 + the revision), stock/ (released
# qubes-release 4.3-6), repo-devel/ (released qubes-repo-devel 4.3.9-1).
set -uo pipefail
LANE=RESUBMIT-V3-qubes-release
W=/root/e2e/rv3qr-38
UPDATEVM="$(qubes-prefs updatevm)"
STOCK="$W/stock/qubes-release-4.3-6.fc41.noarch.rpm $W/stock/qubes-release-notes-4.3-6.fc41.noarch.rpm"
REV="$W/rev/qubes-release-4.3-6.1001.fc41.noarch.rpm $W/rev/qubes-release-notes-4.3-6.1001.fc41.noarch.rpm"
DEVEL_PKG=$W/repo-devel/qubes-repo-devel-4.3.9-1.fc41.noarch.rpm
Y=https://yum.qubes-os.org
F41=https://archives.fedoraproject.org/pub/archive/fedora/linux/releases/41/Everything/x86_64/os/Packages/t/tree-2.1.0-6.fc41.x86_64.rpm
exec 9>/root/e2e/LOCK
echo "[*] waiting for /root/e2e/LOCK"
flock -w 7200 9 || { echo "lock timeout"; exit 1; }
BOOT=$(cat /proc/sys/kernel/random/boot_id)
swaplog() { echo "$(date -u +%FT%TZ) $LANE $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }

keys() { rpm -qa gpg-pubkey --qf '  %{VERSION}  %{SUMMARY}\n' | sort; }
fresh_install_keys() { rpm --import /etc/pki/rpm-gpg/*; }  # what the R4.3.2 installer's 50-qubes.ks runs
key_units() {  # transient units whose command handles RPM keys: $1 = text the command contains
    for u in $(systemctl list-units --all --no-legend --plain 'run-*.timer' | awk '{print $1}'); do
        systemctl cat "${u%.timer}.service" 2>/dev/null | grep -qF -- "$1" && echo "${u%.timer}"
    done
}
wait_unit() {  # waits until the unit's timer fired and its service ended, then shows its journal
    local u=$1 end=$(( $(date +%s) + 600 ))
    echo "  timer $u: due $(systemctl show -p NextElapseUSecRealtime --value "$u.timer")"
    until journalctl -u "$u.service" -o cat --no-pager 2>/dev/null | grep -q -E 'Deactivated successfully|Failed with result'; do
        [ "$(date +%s)" -ge "$end" ] && { echo "  timeout waiting for $u"; break; }
        sleep 5
    done
    journalctl -u "$u.service" --no-pager -o short-iso | sed 's/^/  | /'
}
stop_key_units() {
    for u in $(key_units gpg-pubkey) $(key_units RPM-GPG-KEY); do
        systemctl stop "$u.timer" "$u.service" 2>/dev/null && echo "  stopped $u"
    done
}
send_and_update() {  # $1 = RPM file name inside the UpdateVM
    qvm-run -q "$UPDATEVM" "echo /tmp/rv3qr-38/$1 > /tmp/rv3qr-38/target"
    /usr/bin/qubes-dom0-update --clean --downloadonly -y 2>&1 | tail -n 12
    echo "qubes-dom0-update exit: ${PIPESTATUS[0]}"
    ls /var/lib/qubes/updates/rpm/ 2>/dev/null | sed 's/^/  received: /'
    [ -s /var/lib/qubes/updates/errors ] && sed 's/^/  errors: /' /var/lib/qubes/updates/errors
}
restore() {
    set +e
    echo; echo "=== restore"
    stop_key_units
    if rpm -q --quiet qubes-repo-devel; then rpm -e qubes-repo-devel; stop_key_units; fi
    if [ "$(rpm -q qubes-release)" != qubes-release-4.3-6.fc41.noarch ]; then
        rpm -Uvh --oldpackage $STOCK >/dev/null
        swaplog "REVERT qubes-release-4.3-6.fc41"
    fi
    stop_key_units
    fresh_install_keys
    qvm-run -q -u root "$UPDATEVM" 'mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh && umount /usr/lib/qubes/qubes-download-dom0-updates.sh; rm -rf /tmp/rv3qr-38'
    rm -rf /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata /var/lib/qubes/updates/errors
    mkdir -p /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    chown user:qubes /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    chmod 0775 /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    rpm -V qubes-release qubes-release-notes && echo "rpm -V qubes-release qubes-release-notes: clean"
    rpm -q qubes-release qubes-release-notes qubes-repo-devel
    ls /etc/yum.repos.d/qubes-devel-host.repo 2>&1
    echo "pending key units: $(key_units gpg-pubkey) $(key_units RPM-GPG-KEY)"
    keys
    rm -rf "$W"
    swaplog "END stock qubes-release-4.3-6 restored, qubes-repo-devel removed, fresh-install key set restored, UpdateVM download script unmounted"
}
trap restore EXIT

echo "=== environment"
echo "hostname: $(hostname)  boot_id: $BOOT  date: $(date -u +%FT%TZ)"
cat /etc/qubes-release; echo "updatevm: $UPDATEVM"
rpm -q qubes-release qubes-core-dom0-linux qubes-rpm-oxide rpm dnf5 systemd
sha256sum $STOCK $REV $DEVEL_PKG
rpmkeys -K $STOCK $DEVEL_PKG
echo "dom0 rpmdb keys before (fresh-install set):"; keys
swaplog "START qubes-release 4.3-6 -> 4.3-6.1001 (release4.3 + revision of qubes-qubes-release#38 of 16 Dec, CI build) with its real 5-minute timers; real qubes-repo-devel 4.3.9-1 for a few minutes; UpdateVM download script bind-mounted; stock restored at the end"

echo; echo "=== UpdateVM ($UPDATEVM): fetch a devel build, its R4.3 counterpart and a Fedora 41 package"
qvm-run -q -u root "$UPDATEVM" 'mkdir -p /tmp/rv3qr-38 && chmod 777 /tmp/rv3qr-38'
qvm-run -q --pass-io "$UPDATEVM" "cd /tmp/rv3qr-38 && curl -fsSO $Y/devel/current-testing/host/fc41/rpm/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm && curl -fsSO $Y/r4.3/current/host/fc41/rpm/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm && curl -fsSO $F41 && ls -l"
qvm-run -q -u root --pass-io "$UPDATEVM" 'cat > /tmp/rv3qr-38/send.sh && chmod 755 /tmp/rv3qr-38/send.sh && mount --bind /tmp/rv3qr-38/send.sh /usr/lib/qubes/qubes-download-dom0-updates.sh' <<'EOF'
#!/bin/sh
# stands in for a compromised UpdateVM: send the chosen signed RPM instead of running dnf
exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent "$(cat /tmp/rv3qr-38/target)"
EOF

echo; echo "=== 1. BEFORE: stock qubes-release-4.3-6, the UpdateVM sends the devel build"
send_and_update qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
rpm -qp --qf '  signed by key: %{RSAHEADER:pgpsig}\n' /var/lib/qubes/updates/rpm/*.rpm 2>/dev/null

echo; echo "=== 2. AFTER: qubes-release-4.3-6.1001 installed with dnf (unsigned CI build, so --nogpgcheck), real timer"
swaplog "SWAP qubes-release-4.3-6.1001.fc41"
date -u +"installed at %FT%TZ"
dnf -y --nogpgcheck --disablerepo='*' upgrade $REV 2>&1 | tail -n 6
u=$(key_units qubes-repo-devel | tail -n 1); wait_unit "$u"
echo "dom0 rpmdb keys after the timer fired:"; keys
echo "/etc/pki/rpm-gpg:"; ls /etc/pki/rpm-gpg | sed 's/^/  /'
echo "--- the UpdateVM sends the devel build again"
send_and_update qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
echo "--- regression: the UpdateVM sends the R4.3 build"
send_and_update qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
echo "--- regression: the UpdateVM sends a Fedora 41 package"
send_and_update tree-2.1.0-6.fc41.x86_64.rpm

echo; echo "=== 3. qubes-repo-devel installed after the update, before the timer fires (fresh-install key set again)"
rpm -Uvh --oldpackage $STOCK >/dev/null; stop_key_units; fresh_install_keys
echo "keys:"; keys
date -u +"installed at %FT%TZ"
dnf -y --nogpgcheck --disablerepo='*' upgrade $REV 2>&1 | tail -n 3
dnf -y --disablerepo='*' install $DEVEL_PKG 2>&1 | tail -n 3
grep -E '^\[|^enabled' /etc/yum.repos.d/qubes-devel-host.repo | sed 's/^/  qubes-devel-host.repo: /'
u_devel=$(key_units RPM-GPG-KEY-qubes-devel-primary | tail -n 1); u_rel=$(key_units qubes-repo-devel | tail -n 1)
wait_unit "$u_devel"; wait_unit "$u_rel"
echo "dom0 rpmdb keys with qubes-repo-devel installed:"; keys
echo "--- qubes-repo-devel removed again; its own %postun removes the devel key"
dnf -y --disablerepo='*' remove qubes-repo-devel 2>&1 | tail -n 3
u=$(key_units 'rpm -e gpg-pubkey-1cbe626c' | tail -n 1); wait_unit "$u"
echo "dom0 rpmdb keys:"; keys

echo; echo "=== 4. REVERTED: stock qubes-release-4.3-6 from the fresh-install key set, real timer"
rpm -Uvh --oldpackage $STOCK >/dev/null
swaplog "REVERT qubes-release-4.3-6.fc41 (reverted arm)"
fresh_install_keys
echo "keys:"; keys
u=$(key_units 'rpm -e gpg-pubkey-fdb19c98' | tail -n 1); wait_unit "$u"
echo "dom0 rpmdb keys after the stock timer fired:"; keys
echo "--- the UpdateVM sends the devel build"
send_and_update qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
echo "E2E-DONE"
