#!/bin/bash
# RESUBMIT-CODE-core-admin-linux: end-to-end runs for the revision of QubesOS/qubes-core-admin-linux#254
# (e2e-v2.sh of the published #254 proof, with W changed and case J5 added)
# Private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host, KSM on at L0). Run as root in dom0:
#   e2e-v3.sh <label> fake    stand-in UpdateVM cases (S1-S4, S6, J1-J5, U)
#   e2e-v3.sh <label> real    normal use with the real download script (R1-R4)
#   e2e-v3.sh <label> j5      case J5 alone (runj5.sh; the J5 inside the fake runs found no key to remove)
set -uo pipefail
LABEL=${1:?label}
SET=${2:?fake|real}
W=/root/completion-20261212/RESUBMIT-CODE-core-admin-linux
T=/tmp/r2
UPDATEVM=$(qubes-prefs updatevm)
QLOG=/var/log/qubes/qrexec.$UPDATEVM.log
U=/var/lib/qubes/updates
STABLE=qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
DEVEL=qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
UNSTABLE=kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
R44=r44/qubes-release-4.3-6.fc41.noarch.rpm

hdr() { echo; echo "=== [$LABEL] $*"; }
mark() { wc -l < "$QLOG"; }
since() {
    tail -n +"$(( $1 + 1 ))" "$QLOG" |
        grep -vE 'notifcation daemon|notification-proxy-server|RUST_BACKTRACE|^$' |
        sed 's/^/    qrexec log | /'
}
state() {
    local f
    echo "  $U/rpm: $(ls "$U/rpm" 2>/dev/null | tr '\n' ' ')"
    echo "  $U/repodata/repomd.xml: $([ -f "$U/repodata/repomd.xml" ] && echo present || echo absent)"
    echo "  $U/keyring.asc: $([ -e "$U/keyring.asc" ] && echo present || echo absent)"
    for f in "$U"/rpm/*.rpm; do
        [ -f "$f" ] || continue
        echo "  $(basename "$f"): $(LC_ALL=C rpm -qpi "$f" 2>/dev/null | grep -m1 '^Signature')"
    done
}
clean() { rm -rf "$U/rpm" "$U/repodata" "$U/errors"; }
vm() { qvm-run -q --pass-io "$UPDATEVM" "$1"; }
fake_on() { qvm-run -q -u root "$UPDATEVM" "mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh || mount --bind $T/fake-download.sh /usr/lib/qubes/qubes-download-dom0-updates.sh"; }
fake_off() { qvm-run -q -u root "$UPDATEVM" 'if mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh; then umount /usr/lib/qubes/qubes-download-dom0-updates.sh; fi'; }
mode() { vm "echo '$1' > $T/mode"; }

# Print the keys in keyring.asc while qubes-dom0-update ($1 = its PID) runs
keys_during() {
    local d
    while kill -0 "$1" 2>/dev/null && [ ! -e "$U/keyring.asc" ]; do sleep 0.1; done
    d=$(mktemp -d)
    if cp "$U/keyring.asc" "$d/k.asc" 2>/dev/null; then
        echo "  keyring.asc while qubes-dom0-update runs: mode $(stat -c %a "$U/keyring.asc" 2>/dev/null), keys:"
        rpmkeys --dbpath "$d/db" --import "$d/k.asc"
        rpm --dbpath "$d/db" -qa gpg-pubkey --qf '    %{VERSION}  %{SUMMARY}\n' | sort
    else
        echo "  keyring.asc while qubes-dom0-update runs: not created"
    fi
    rm -rf "$d"
}
# Run qubes-dom0-update with the given options (as root; QDU_UMASK sets its umask)
dom0_update() {
    local m pid rc
    m=$(mark)
    echo "  \$ ${QDU_UMASK:+umask $QDU_UMASK; }qubes-dom0-update $*"
    ( [ -n "${QDU_UMASK:-}" ] && umask "$QDU_UMASK"; exec timeout 1500 qubes-dom0-update "$@" ) > "$W/out" 2>&1 &
    pid=$!
    keys_during "$pid"
    wait "$pid"; rc=$?
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 25 | sed 's/^/    | /'
    echo "  exit: $rc"
    state
    since "$m"
}

env_info() {
    hdr "environment"
    echo "hostname: $(hostname)  boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
    echo "private nested Qubes OS 4.3.2 lab (QEMU/KVM on an AWS host), KSM on at L0"
    cat /etc/qubes-release
    echo "updatevm: $UPDATEVM, template $(qvm-prefs "$UPDATEVM" template)"
    rpm -q qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install qubes-release qubes-utils-libs rpm dnf5 \
        xen-hypervisor qubes-rpm-oxide tzdata
    echo "keys in dom0's RPM database:"
    rpm -qa gpg-pubkey --qf '  %{VERSION}  %{SUMMARY}\n' | sort
    sha256sum /usr/bin/qubes-dom0-update /usr/libexec/qubes/qubes-receive-updates
    if [ -e /usr/lib/qubes/qubes-export-repo-keys ]; then sha256sum /usr/lib/qubes/qubes-export-repo-keys
    else echo "/usr/lib/qubes/qubes-export-repo-keys: not installed"; fi
    rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
}
setup_vm() {
    local f
    qvm-start --skip-if-running "$UPDATEVM"
    qvm-run -q -u root "$UPDATEVM" "mkdir -p $T/r44 && chmod -R 777 $T"
    for f in "$STABLE" "$DEVEL" "$UNSTABLE" "$R44" sender.py fake-download.sh; do
        vm "cat > $T/$f" < "$W/in/$f"
    done
    vm "chmod 755 $T/fake-download.sh; cd $T && sha256sum *.rpm r44/*.rpm sender.py fake-download.sh" | sed 's/^/  updatevm: /'
}

s1() {
    hdr "S1 $1: the UpdateVM sends the R4.3-signed package while no qubes-dom0-update runs"
    local m
    clean; m=$(mark)
    echo "  updatevm\$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent $STABLE"
    vm "/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent $T/$STABLE; echo \"  sender exit: \$?\""
    sleep 1
    state; since "$m"
}
s2() {
    hdr "S2: during qubes-dom0-update the UpdateVM sends a devel-signed package (that repository is not enabled)"
    clean; fake_on; mode "$DEVEL"
    dom0_update --clean --downloadonly -y
}
s3() {
    hdr "S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)"
    local m pid rc
    clean; fake_on; mode parallel
    m=$(mark)
    timeout 1500 qubes-dom0-update --clean --downloadonly -y > "$W/out" 2>&1 &
    pid=$!
    while kill -0 "$pid" 2>/dev/null && ! pgrep -f /usr/libexec/qubes/qfile-dom0-unpacker >/dev/null; do sleep 0.1; done
    sleep 2.5
    echo "  qfile-dom0-unpacker processes 2.5 s after the first transfer started: $(pgrep -c -f /usr/libexec/qubes/qfile-dom0-unpacker)"
    wait "$pid"; rc=$?
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 8 | sed 's/^/    | /'
    echo "  exit: $rc"
    state; since "$m"
}
s4() {
    hdr "S4: during qubes-dom0-update the UpdateVM sends an unstable-signed package"
    fake_on; mode "$UNSTABLE"
    echo "  -- without --enablerepo"; clean
    dom0_update --clean --downloadonly -y
    echo "  -- with --enablerepo=qubes-dom0-unstable"; clean
    dom0_update --clean --downloadonly -y --enablerepo=qubes-dom0-unstable
}
j1() {
    hdr "J1: release change as qubes-dist-upgrade STAGE 2 does it, with --releasever=4.4; the UpdateVM sends qubes-release signed with the stand-in R4.4 key"
    clean; fake_on; mode "$R44"
    dom0_update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
    rpm -q qubes-release
}
j1b() {
    hdr "J1b: the same package (stand-in R4.4 key, imported in dom0's RPM database) during a plain update"
    clean; fake_on; mode "$R44"
    dom0_update --clean --downloadonly -y
}
j5() {
    hdr "J5: the stand-in R4.4 key is in /etc/pki/rpm-gpg but not in dom0's RPM database; release change with --releasever=4.4, the UpdateVM sends qubes-release signed with that key"
    local k
    k=$(rpm -q gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' | grep -- '-93717b0f-')
    echo "  removing the stand-in key from dom0's RPM database: ${k:-none found}"
    [ -n "$k" ] && rpm -e "$k"
    rpm -qa gpg-pubkey --qf '    %{VERSION}  %{SUMMARY}\n' | sort
    clean; fake_on; mode "$R44"
    dom0_update --clean --best --allowerasing -y --action=update --releasever=4.4 qubes-release
    rpm -q qubes-release
    echo "  importing the stand-in key again, as setup did"
    rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.4-primary
    rpm -qa gpg-pubkey --qf '    %{VERSION}  %{SUMMARY}\n' | sort
}
j2() {
    hdr "J2: --repo=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package"
    clean; fake_on; mode "$UNSTABLE"
    dom0_update --clean --downloadonly -y --repo=qubes-dom0-unstable
}
j3() {
    hdr "J3: --setopt=qubes-dom0-unstable.enabled=1, the UpdateVM sends the unstable-signed package"
    clean; fake_on; mode "$UNSTABLE"
    dom0_update --clean --downloadonly -y --setopt=qubes-dom0-unstable.enabled=1
}
j4() {
    hdr "J4: --repoid=qubes-dom0-unstable, the UpdateVM sends the unstable-signed package"
    clean; fake_on; mode "$UNSTABLE"
    dom0_update --clean --downloadonly -y --repoid=qubes-dom0-unstable
}
u77() {
    hdr "U: qubes-dom0-update run with umask 077, the UpdateVM sends the R4.3-signed package"
    clean; fake_on; mode "$STABLE"
    QDU_UMASK=077 dom0_update --clean --downloadonly -y
}
s6() {
    hdr "S6: the UpdateVM side fails before sending anything"
    clean; fake_on; mode fail
    dom0_update --clean --downloadonly -y
}

r1() {
    hdr "R1: normal dom0 update the way the 4.3 updater GUI runs it, with a real update available"
    fake_off; clean
    echo "  -- make an update available: downgrade tzdata through qubes-dom0-update"
    dom0_update --action=downgrade -y tzdata
    rpm -q tzdata
    echo "  -- the GUI's calls (progress_page.py), as user: --refresh --check-only, then -y"
    local m rc
    m=$(mark)
    echo "  \$ sudo -u user sudo qubes-dom0-update --refresh --check-only"
    sudo -u user sudo qubes-dom0-update --refresh --check-only > "$W/out" 2>&1; rc=$?
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 12 | sed 's/^/    | /'; echo "  exit: $rc"
    echo "  \$ sudo -u user sudo qubes-dom0-update -y"
    sudo -u user sudo qubes-dom0-update -y > "$W/out" 2>&1 &
    keys_during $!; wait $!; rc=$?
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 25 | sed 's/^/    | /'; echo "  exit: $rc"
    state; since "$m"
    rpm -q tzdata
}
r2() {
    hdr "R2: --enablerepo=qubes-dom0-current-testing (testing repository), real download"
    fake_off; clean
    local t0
    t0=$(rpm -q --qf '%{INSTALLTIME}' qubes-utils)
    dom0_update --enablerepo=qubes-dom0-current-testing --action=reinstall -y qubes-utils
    echo "  qubes-utils $(rpm -q qubes-utils), INSTALLTIME before/after: $t0 / $(rpm -q --qf '%{INSTALLTIME}' qubes-utils)"
}
r3() {
    hdr "R3: qubes-dist-upgrade STAGE 2 call with --releasever of the running release, real download"
    fake_off; clean
    local t0
    dom0_update --clean --best --allowerasing -y --action=update --releasever=4.3 qubes-release
    t0=$(rpm -q --qf '%{INSTALLTIME}' qubes-release)
    echo "  -- the same with --action=reinstall, so that qubes-release is downloaded and received"
    dom0_update --clean --best --allowerasing -y --action=reinstall --releasever=4.3 qubes-release
    echo "  qubes-release $(rpm -q qubes-release), INSTALLTIME before/after: $t0 / $(rpm -q --qf '%{INSTALLTIME}' qubes-release)"
}
r4() {
    hdr "R4: check for updates (--check-only)"
    fake_off; clean
    dom0_update --check-only
}

env_info
setup_vm
case "$SET" in
    fake) s1 "(no update running)"; s2; s3; s4; j1; j1b; j5; j2; j3; j4; u77; s6
          s1 "(after the qubes-dom0-update runs above)" ;;
    real) r1; r2; r3; r4 ;;
    j5) j5 ;;
esac
fake_off
clean
echo; echo "=== [$LABEL] $SET done $(date -u +%FT%TZ)"
