#!/bin/bash
# R1: end-to-end check of the keyring revision of QubesOS/qubes-core-admin-linux#254
# Nested Qubes OS 4.3.2 lab "r1" (QEMU/KVM on aws3, KSM on at L0). Run as root in dom0:
#   e2e-keyring.sh stock|control|revision
set -uo pipefail
PHASE=${1:?usage: e2e-keyring.sh stock|control|revision}
W=/root/completion-20261212/R1
UPDATEVM=$(qubes-prefs updatevm)
QLOG=/var/log/qubes/qrexec.$UPDATEVM.log
U=/var/lib/qubes/updates
STABLE=qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
DEVEL=qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
UNSTABLE=kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm

hdr() { echo; echo "=== [$PHASE] $*"; }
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
fake_on() { qvm-run -q -u root "$UPDATEVM" 'mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh || mount --bind /tmp/r1/fake-download.sh /usr/lib/qubes/qubes-download-dom0-updates.sh'; }
fake_off() { qvm-run -q -u root "$UPDATEVM" 'if mountpoint -q /usr/lib/qubes/qubes-download-dom0-updates.sh; then umount /usr/lib/qubes/qubes-download-dom0-updates.sh; fi'; }
mode() { vm "echo '$1' > /tmp/r1/mode"; }

# Print the keys in the keyring of a running qubes-dom0-update ($1 = its PID)
keys_during() {
    local d
    while kill -0 "$1" 2>/dev/null && [ ! -e "$U/keyring.asc" ]; do sleep 0.1; done
    d=$(mktemp -d)
    if cp "$U/keyring.asc" "$d/k.asc" 2>/dev/null; then
        rpmkeys --dbpath "$d/db" --import "$d/k.asc"
        echo "  keyring.asc while qubes-dom0-update runs:"
        rpm --dbpath "$d/db" -qa gpg-pubkey --qf '    %{VERSION}  %{SUMMARY}\n' | sort
    else
        echo "  keyring.asc while qubes-dom0-update runs: not created"
    fi
    rm -rf "$d"
}
# Run qubes-dom0-update with the given options, show its output and the result
dom0_update() {
    local m pid rc
    m=$(mark)
    echo "  \$ qubes-dom0-update $*"
    timeout 1200 qubes-dom0-update "$@" > "$W/out" 2>&1 &
    pid=$!
    keys_during "$pid"
    wait "$pid"; rc=$?
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 20 | sed 's/^/    | /'
    echo "  exit: $rc"
    state
    since "$m"
}

env_info() {
    hdr "environment"
    echo "hostname: $(hostname)  boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
    echo "nested lab r1 on aws3 (QEMU/KVM), KSM on at L0"
    cat /etc/qubes-release
    echo "updatevm: $UPDATEVM, template $(qvm-prefs "$UPDATEVM" template)"
    rpm -q qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install rpm dnf5 xen-hypervisor
    echo "keys in dom0's RPM database:"
    rpm -qa gpg-pubkey --qf '  %{VERSION}  %{SUMMARY}\n' | sort
    sha256sum /usr/bin/qubes-dom0-update /usr/libexec/qubes/qubes-receive-updates
    rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
}
setup_vm() {
    local f
    qvm-start --skip-if-running "$UPDATEVM"
    qvm-run -q -u root "$UPDATEVM" 'mkdir -p /tmp/r1 && chmod 777 /tmp/r1'
    for f in "$STABLE" "$DEVEL" "$UNSTABLE" sender.py fake-download.sh; do
        vm "cat > /tmp/r1/$f" < "$W/in/$f"
    done
    vm 'chmod 755 /tmp/r1/fake-download.sh; cd /tmp/r1 && sha256sum *.rpm sender.py fake-download.sh' | sed 's/^/  updatevm: /'
}

s1() {
    hdr "S1 $1: the UpdateVM sends a Qubes-signed package while no qubes-dom0-update runs"
    local m
    clean; m=$(mark)
    echo "  updatevm\$ qrexec-client-vm dom0 qubes.ReceiveUpdates qfile-agent $STABLE"
    vm "/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent /tmp/r1/$STABLE; echo \"  sender exit: \$?\""
    sleep 1
    state; since "$m"
}
s2() {
    hdr "S2: during qubes-dom0-update the UpdateVM sends a package signed by the devel key (that repository is not enabled)"
    clean; fake_on; mode "$DEVEL"
    dom0_update --clean --downloadonly -y
}
s3() {
    hdr "S3: during qubes-dom0-update the UpdateVM opens 4 transfers at once (16 MiB each, held open 8 s)"
    local m pid rc
    clean; fake_on; mode parallel
    m=$(mark)
    timeout 1200 qubes-dom0-update --clean --downloadonly -y > "$W/out" 2>&1 &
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
    hdr "S4: during qubes-dom0-update the UpdateVM sends a package signed by the R4.3 unstable key"
    fake_on; mode "$UNSTABLE"
    echo "  -- without --enablerepo"; clean
    dom0_update --clean --downloadonly -y
    echo "  -- with --enablerepo=qubes-dom0-unstable"; clean
    dom0_update --clean --downloadonly -y --enablerepo=qubes-dom0-unstable
}
s6() {
    hdr "S6: the UpdateVM side fails before sending anything"
    clean; fake_on; mode fail
    dom0_update --clean --downloadonly -y
}
s5() {
    hdr "S5: regression with the real download script: download, install from the cache, check for updates"
    local t0
    fake_off; clean
    dom0_update --downloadonly --action=reinstall -y qubes-rpm-oxide
    t0=$(rpm -q --qf '%{INSTALLTIME}' qubes-rpm-oxide)
    dom0_update --action=reinstall -y qubes-rpm-oxide
    echo "  qubes-rpm-oxide INSTALLTIME before/after the install run: $t0 / $(rpm -q --qf '%{INSTALLTIME}' qubes-rpm-oxide)"
    dom0_update --check-only
}

env_info
setup_vm
s1 "(start)"
s2
s3
s4
if [ "$PHASE" = revision ]; then
    s6
    s5
    s1 "(after a finished qubes-dom0-update run)"
fi
fake_off
clean
echo; echo "=== [$PHASE] done $(date -u +%FT%TZ)"
