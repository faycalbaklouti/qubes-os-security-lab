#!/bin/bash
set -euo pipefail

WORKDIR=/root/e2e/exp-u1-ver
LOCKFILE=/root/e2e/LOCK
SWAPLOG=/root/e2e/SWAP.log
UPDATEVM="$(qubes-prefs updatevm)"

exec 9>"$LOCKFILE"
echo "[*] Acquiring $LOCKFILE ..."
flock -w 300 9

stop_qubes_release_timers() {
    local u
    for u in $(systemctl list-units --all --no-legend 'run-*.timer' 'run-*.service' 2>/dev/null | awk '/rpm -e/ || /rpm --import/ {print $1}'); do
        systemctl stop "$u" 2>/dev/null || true
        systemctl reset-failed "$u" 2>/dev/null || true
    done
}

cleanup() {
    set +e
    echo "[*] Running cleanup and restoring stock state ..."
    if mountpoint -q /var/tmp; then
        fuser -km /var/tmp >/dev/null 2>&1 || true
        sleep 0.5
        umount /var/tmp || umount -l /var/tmp || true
    fi
    qvm-run -u root --nogui -q "$UPDATEVM" "
        if mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh; then
            umount /usr/lib/qubes/qubes-download-dom0-updates.sh || true
        fi
        pkill -f '/tmp/exp-u1-ver/sender.py' 2>/dev/null || true
        rm -rf /tmp/exp-u1-ver
    " 2>/dev/null || true
    sleep 0.5

    # Restore stock qubes-release and qubes-core-dom0-linux if modified
    if [ "$(rpm -q --qf '%{NVR}' qubes-release 2>/dev/null)" != "qubes-release-4.3-6.fc41" ]; then
        rpm -Uvh --oldpackage --replacepkgs \
            "$WORKDIR/rpms/stock/qubes-release-4.3-6.fc41.noarch.rpm" \
            "$WORKDIR/rpms/stock/qubes-release-notes-4.3-6.fc41.noarch.rpm" >/dev/null
        stop_qubes_release_timers
        echo "$(date -u +%FT%TZ) EXP-U1-ver REVERT qubes-release-4.3-6.fc41" >> "$SWAPLOG"
    fi
    stop_qubes_release_timers

    if [ "$(rpm -q --qf '%{NVR}' qubes-core-dom0-linux 2>/dev/null)" != "qubes-core-dom0-linux-4.3.26-1.fc41" ]; then
        rpm -Uvh --oldpackage --replacepkgs \
            "$WORKDIR/rpms/stock/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm" \
            "$WORKDIR/rpms/stock/qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm" >/dev/null
        echo "$(date -u +%FT%TZ) EXP-U1-ver REVERT qubes-core-dom0-linux-4.3.26-1.fc41" >> "$SWAPLOG"
    fi

    # Restore stock fresh-install 5 keys so shared lab matches initial baseline
    rpm --import /etc/pki/rpm-gpg/* 2>/dev/null || true
    rm -f /run/qubes/qubes-receive-updates.lock
    rm -rf /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata /var/lib/qubes/updates/errors
    mkdir -p /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    chown user:qubes /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata
    chmod 0775 /var/lib/qubes/updates/rpm /var/lib/qubes/updates/repodata

    echo "=== FINAL CLEANUP VERIFICATION (rpm -V) ==="
    rpm -V qubes-release qubes-release-notes qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install qubes-rpm-oxide && echo "rpm -V: ALL CLEAN"
    echo "Final installed packages:"
    rpm -q qubes-release qubes-release-notes qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install qubes-rpm-oxide
    echo "Final rpmdb keys:"
    rpm -qa gpg-pubkey --qf "  %{NAME}-%{VERSION}-%{RELEASE}  %{SUMMARY}\n" | sort
}
trap cleanup EXIT

echo "=================================================================="
echo "HOST & ENVIRONMENT BASELINE"
echo "=================================================================="
echo "hostname: $(hostname)"
echo "boot_id:  $(cat /proc/sys/kernel/random/boot_id)"
echo "date_utc: $(date -u +%FT%TZ)"
echo "release:  $(cat /etc/qubes-release)"
echo "ksm_run:  $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A)"
echo "updatevm: $UPDATEVM"
rpm -q qubes-release qubes-release-notes qubes-core-dom0-linux qubes-core-admin-client anaconda-core qubes-rpm-oxide rpm dnf5
echo "--- Stock dom0 rpmdb gpg-pubkeys ---"
rpm -qa gpg-pubkey --qf "  %{NAME}-%{VERSION}-%{RELEASE}  %{INSTALLTIME:date}  %{SUMMARY}\n"
echo "--- Stock /etc/pki/rpm-gpg files ---"
ls -la /etc/pki/rpm-gpg/
echo "--- Stock /usr/share/anaconda/post-scripts/50-qubes.ks ---"
cat /usr/share/anaconda/post-scripts/50-qubes.ks

# Prepare UpdateVM (sys-firewall) helper directory
qvm-run -u root --nogui -q "$UPDATEVM" "mkdir -p /tmp/exp-u1-ver && chmod 777 /tmp/exp-u1-ver"
qvm-run --nogui --pass-io "$UPDATEVM" "cat > /tmp/exp-u1-ver/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm" < "$WORKDIR/rpms/test-pkgs/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm"
qvm-run --nogui --pass-io "$UPDATEVM" "cat > /tmp/exp-u1-ver/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm" < "$WORKDIR/rpms/test-pkgs/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm"
qvm-run --nogui --pass-io "$UPDATEVM" "cat > /tmp/exp-u1-ver/sender.py && chmod +x /tmp/exp-u1-ver/sender.py" < "$WORKDIR/sender.py"
qvm-run -u root --nogui --pass-io "$UPDATEVM" "cat > /tmp/exp-u1-ver/mock-download.sh && chmod 755 /tmp/exp-u1-ver/mock-download.sh && mount --bind /tmp/exp-u1-ver/mock-download.sh /usr/lib/qubes/qubes-download-dom0-updates.sh" <<'MOCK'
#!/bin/bash
set -e
TARGET_RPM="$(cat /tmp/exp-u1-ver/target.rpm)"
exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent "$TARGET_RPM"
MOCK

echo
echo "=================================================================="
echo "PART 1: EXP-U1-01 LIVE END-TO-END TEST (UpdateVM -> dom0)"
echo "=================================================================="
echo "--- [1A] PRE-FIX: Stock R4.3.2 dom0 receives devel-signed qubes-rpm-oxide-0.2.9-1.1.fc41 via real UpdateVM ($UPDATEVM) ---"
qvm-run --nogui "$UPDATEVM" "echo /tmp/exp-u1-ver/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm > /tmp/exp-u1-ver/target.rpm"
set +e
/usr/bin/qubes-dom0-update --clean --downloadonly -y
RC_PRE=$?
set -e
echo "qubes-dom0-update --downloadonly exit code (PRE-FIX, devel-signed RPM): $RC_PRE"
ls -la /var/lib/qubes/updates/rpm/ /var/lib/qubes/updates/repodata/
echo "--- Running real dom0 dnf5 transaction + GPG verification check (tsflags=test) on received devel RPM ---"
dnf upgrade -y --setopt=tsflags=test '--exclude=qubes-template-*'

echo
echo "--- [1B] ADVERSARIAL CHECK: Upstream & EXP-U1 multi-arg 'rpm -e \$remove_keys' bug ---"
set +e
rpm -e --test gpg-pubkey-fdb19c98-56fd6333 gpg-pubkey-b8d0b898-663c8aa7 gpg-pubkey-1cbe626c-6942a63f
echo "Multi-arg rpm -e exit code when first old key is absent: $?"
set -e

echo
echo "--- [1C] POST-FIX: Install built patched qubes-release-4.3-6.1.fc41.noarch.rpm ---"
echo "$(date -u +%FT%TZ) EXP-U1-ver SWAP qubes-release-4.3-6.1.fc41" >> "$SWAPLOG"
rpm -Uvh "$WORKDIR/rpms/patched/qubes-release-4.3-6.1.fc41.noarch.rpm" "$WORKDIR/rpms/patched/qubes-release-notes-4.3-6.1.fc41.noarch.rpm"
stop_qubes_release_timers
echo "--- Files now in /etc/pki/rpm-gpg/ ---"
ls -la /etc/pki/rpm-gpg/
echo "--- Executing patched qubes-release %posttrans key cleanup command immediately ---"
remove_keys="gpg-pubkey-fdb19c98-56fd6333 gpg-pubkey-12c944d0-5d5156ab gpg-pubkey-03fa5082-546c9ad2 gpg-pubkey-0c8231bf-546e0afc gpg-pubkey-a3c773ad-546e036b gpg-pubkey-9e2795e9-58bd5efe gpg-pubkey-4022e393-59ba4d79 gpg-pubkey-7bb6de87-593f289b gpg-pubkey-8e34d89f-633c3eb9 gpg-pubkey-5323552a-6112bcdc gpg-pubkey-beb24936-659c9647 gpg-pubkey-b8d0b898-663c8aa7 gpg-pubkey-9f30ddd4-6a884ae5"
rpm -q qubes-repo-devel >/dev/null 2>&1 || remove_keys="$remove_keys gpg-pubkey-1cbe626c-6942a63f"
import_keys="/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable"
sh -c 'for k in $0; do rpm -q "$k" >/dev/null 2>&1 && rpm -e "$k"; done; for k in $1; do [ -e "$k" ] && rpm --import "$k"; done' "$remove_keys" "$import_keys"
echo "--- dom0 rpmdb gpg-pubkeys AFTER patched qubes-release ---"
rpm -qa gpg-pubkey --qf "  %{NAME}-%{VERSION}-%{RELEASE}  %{SUMMARY}\n" | sort

echo "--- Testing patched 50-qubes.ks logic against a temp rpmdb even when all 5 key files exist ---"
TD_KS="$(mktemp -d)"
rpm --dbpath "$TD_KS" --initdb
mkdir -p "$TD_KS/gpg"
rpm2cpio "$WORKDIR/rpms/stock/qubes-release-4.3-6.fc41.noarch.rpm" | (cd "$TD_KS/gpg" && cpio -idm --quiet './etc/pki/rpm-gpg/*')
(
    . /etc/os-release
    for key in "$TD_KS"/gpg/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-*-primary \
               "$TD_KS/gpg/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-${VERSION_ID}-primary" \
               "$TD_KS/gpg/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-${VERSION_ID}-unstable"; do
        [ -e "$key" ] && rpm --dbpath "$TD_KS" --import "$key"
    done
)
echo "Keys imported by patched 50-qubes.ks on VERSION_ID=4.3 (even with all 5 files present):"
rpm --dbpath "$TD_KS" -qa gpg-pubkey --qf "  %{NAME}-%{VERSION}-%{RELEASE}  %{SUMMARY}\n" | sort
rm -rf "$TD_KS"

echo "--- Re-running qubes-dom0-update --downloadonly -y with UpdateVM serving devel-signed RPM (POST-FIX) ---"
set +e
/usr/bin/qubes-dom0-update --clean --downloadonly -y
RC_POST=$?
set -e
echo "qubes-dom0-update --downloadonly exit code (POST-FIX, devel-signed RPM): $RC_POST"
ls -la /var/lib/qubes/updates/
cat /var/lib/qubes/updates/errors || true

echo "--- [1D] REGRESSION CHECK A: Normal R4.3-signed dom0 update (qubes-rpm-oxide-0.2.9-1.fc41) ---"
qvm-run --nogui "$UPDATEVM" "echo /tmp/exp-u1-ver/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm > /tmp/exp-u1-ver/target.rpm"
/usr/bin/qubes-dom0-update --clean --downloadonly -y
echo "qubes-dom0-update --downloadonly exit code (POST-FIX, official R4.3-signed RPM): $?"
ls -la /var/lib/qubes/updates/rpm/ /var/lib/qubes/updates/repodata/

echo "--- [1E] REGRESSION CHECK B: qvm-template repo key configuration & isolated keyring check ---"
qvm-template repolist --all
python3 - <<'PY'
import tempfile, subprocess
from qubesadmin.tools import qvm_template
keys = qvm_template.get_keys_for_repos(["/etc/qubes/repo-templates/qubes-templates.repo"], "4.3")
print("qvm-template resolved repo keys:", keys)
comm_key = keys["qubes-templates-community"]
with tempfile.TemporaryDirectory() as db:
    subprocess.check_call(["rpmkeys", "--dbpath=" + db, "--import", comm_key])
    out = subprocess.check_output(["rpm", "--dbpath=" + db, "-qa", "gpg-pubkey", "--qf", "%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n"]).decode().strip()
    print("qvm-template isolated temp db imported community key:", out)
PY

# Revert qubes-release before Part 2 so Part 2 starts from clean stock packages
rpm -Uvh --oldpackage --replacepkgs \
    "$WORKDIR/rpms/stock/qubes-release-4.3-6.fc41.noarch.rpm" \
    "$WORKDIR/rpms/stock/qubes-release-notes-4.3-6.fc41.noarch.rpm" >/dev/null
stop_qubes_release_timers
echo "$(date -u +%FT%TZ) EXP-U1-ver REVERT qubes-release-4.3-6.fc41" >> "$SWAPLOG"

echo
echo "=================================================================="
echo "PART 2: EXP-U1-02 LIVE END-TO-END TEST (Unsolicited Parallel ReceiveUpdates)"
echo "=================================================================="
echo "--- [2A] POLICY & CALLER CHECK: Non-UpdateVM (sys-net) vs UpdateVM ($UPDATEVM) unsolicited call ---"
SN_LINES=$(wc -l < /var/log/qubes/qrexec.sys-net.log 2>/dev/null || echo 0)
set +e
qvm-run --nogui --pass-io sys-net "/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /bin/true" 2>&1
echo "Non-UpdateVM (sys-net) unsolicited qubes.ReceiveUpdates exit: $?"
set -e
tail -n +"$((SN_LINES + 1))" /var/log/qubes/qrexec.sys-net.log 2>/dev/null | grep -v "notification-proxy\|RUST_BACKTRACE" || true

echo "--- Mounting isolated 64 MiB tmpfs on /var/tmp in dom0 so real statvfs enforces 90% = 57.6 MiB cap ---"
mount -t tmpfs -o size=64m,mode=1777 tmpfs /var/tmp
df -BM /var/tmp

echo "--- [2B] CONTROL: Single unsolicited call from $UPDATEVM sending 60 MiB (> 57.6 MiB per-call cap) ---"
set +e
qvm-run --nogui --pass-io "$UPDATEVM" "/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/bin/python3 /tmp/exp-u1-ver/sender.py overcap.rpm 60 0" 2>&1
echo "Single 60 MiB call exit: $?"
set -e
cat /var/lib/qubes/updates/errors 2>/dev/null || true
df -BM /var/tmp

echo "--- [2C] PRE-FIX: 4 concurrent unsolicited calls from $UPDATEVM (staggered 0.4s), each sending 16 MiB (64 MiB total) and holding ---"
SF_LINES=$(wc -l < /var/log/qubes/qrexec.sys-firewall.log 2>/dev/null || echo 0)
qvm-run --nogui --pass-io "$UPDATEVM" "
    rm -f /tmp/exp-u1-ver/pre-*.log
    for i in 1 2 3 4; do
        (/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/bin/python3 /tmp/exp-u1-ver/sender.py pkg\${i}.rpm 16 8 1.8 >/tmp/exp-u1-ver/pre-\${i}.log 2>&1; echo \"exit=\$?\" >>/tmp/exp-u1-ver/pre-\${i}.log) &
        sleep 0.4
    done
    wait
" &
BG_PRE=$!
sleep 4.5
echo "Active qubes-receive-updates & unpacker processes in dom0 during concurrent calls (PRE-FIX):"
ps -eo user,pid,args | grep -E "qubes-receive-updates|qfile-dom0-unpacker" | grep -v grep || true
echo "Unpack directories in /var/tmp (PRE-FIX):"
ls -ld /var/tmp/qubes-updates-tmp*.UNTRUSTED 2>/dev/null || true
echo "df -h /var/tmp while 4 calls are held open (PRE-FIX):"
df -h /var/tmp
set +e
dd if=/dev/zero of=/var/tmp/dom0-write-probe bs=4096 count=1 2>&1
echo "dom0 write to /var/tmp exit code while 4 calls held open (PRE-FIX): $?"
rm -f /var/tmp/dom0-write-probe
wait "$BG_PRE"
set -e
echo "dom0 /var/log/qubes/qrexec.sys-firewall.log lines (PRE-FIX):"
tail -n +"$((SF_LINES + 1))" /var/log/qubes/qrexec.sys-firewall.log 2>/dev/null | grep -v "notification-proxy\|RUST_BACKTRACE\|^$" || true
df -BM /var/tmp

echo
echo "--- [2D] POST-FIX: Install built patched qubes-core-dom0-linux-4.3.26-1.1.fc41.x86_64.rpm ---"
echo "$(date -u +%FT%TZ) EXP-U1-ver SWAP qubes-core-dom0-linux-4.3.26-1.1.fc41" >> "$SWAPLOG"
rpm -Uvh \
    "$WORKDIR/rpms/patched/qubes-core-dom0-linux-4.3.26-1.1.fc41.x86_64.rpm" \
    "$WORKDIR/rpms/patched/qubes-core-dom0-linux-kernel-install-4.3.26-1.1.fc41.x86_64.rpm"

echo "--- Adversarial lockfile permission check: root invocation first, then normal user-uid qrexec calls ---"
rm -f /run/qubes/qubes-receive-updates.lock
set +e
QREXEC_REMOTE_DOMAIN="$UPDATEVM" /usr/libexec/qubes/qubes-receive-updates </dev/null >/dev/null 2>&1
set -e
ls -la /run/qubes/qubes-receive-updates.lock

echo "--- [2E] POST-FIX: 4 concurrent unsolicited calls from $UPDATEVM (staggered 0.4s), each attempting 16 MiB ---"
SF_LINES=$(wc -l < /var/log/qubes/qrexec.sys-firewall.log 2>/dev/null || echo 0)
qvm-run --nogui --pass-io "$UPDATEVM" "
    rm -f /tmp/exp-u1-ver/post-*.log
    for i in 1 2 3 4; do
        (/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/bin/python3 /tmp/exp-u1-ver/sender.py pkg\${i}.rpm 16 8 1.8 >/tmp/exp-u1-ver/post-\${i}.log 2>&1; echo \"exit=\$?\" >>/tmp/exp-u1-ver/post-\${i}.log) &
        sleep 0.4
    done
    wait
" &
BG_POST=$!
sleep 4.5
echo "Active qubes-receive-updates & unpacker processes in dom0 during concurrent calls (POST-FIX):"
ps -eo user,pid,args | grep -E "qubes-receive-updates|qfile-dom0-unpacker" | grep -v grep || true
echo "Unpack directories in /var/tmp (POST-FIX):"
ls -ld /var/tmp/qubes-updates-tmp*.UNTRUSTED 2>/dev/null || true
echo "df -h /var/tmp while calls are held open (POST-FIX):"
df -h /var/tmp
dd if=/dev/zero of=/var/tmp/dom0-write-probe bs=4096 count=1 2>&1
echo "dom0 write to /var/tmp exit code while calls held open (POST-FIX): $?"
rm -f /var/tmp/dom0-write-probe
wait "$BG_POST" || true
echo "dom0 /var/log/qubes/qrexec.sys-firewall.log lines (POST-FIX):"
tail -n +"$((SF_LINES + 1))" /var/log/qubes/qrexec.sys-firewall.log 2>/dev/null | grep -v "notification-proxy\|RUST_BACKTRACE\|^$" || true
df -BM /var/tmp

umount /var/tmp

echo "--- [2F] POST-FIX REGRESSION CHECK: Real qubes-dom0-update transfer with patched qubes-core-dom0-linux ---"
qvm-run --nogui "$UPDATEVM" "echo /tmp/exp-u1-ver/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm > /tmp/exp-u1-ver/target.rpm"
/usr/bin/qubes-dom0-update --clean --downloadonly -y
echo "qubes-dom0-update --downloadonly exit code (POST-FIX regression): $?"
ls -la /var/lib/qubes/updates/rpm/ /var/lib/qubes/updates/repodata/

echo "=================================================================="
echo "ALL LIVE E2E TESTS COMPLETED SUCCESSFULLY"
echo "=================================================================="
