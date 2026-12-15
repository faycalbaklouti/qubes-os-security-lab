#!/bin/bash
# r44-audit regression run of qubes-core-admin-linux#254 on the R4.4 development lab (installed qubes-core-dom0-linux,
# main f2120f6 here), built from the 254-rework e2e-v2.sh helpers. A stand-in for a compromised UpdateVM
# (scripts/fake-download.sh bind-mounted over qubes-download-dom0-updates.sh) sends one package during
# "qubes-dom0-update --clean --downloadonly -y"; the check is whether dom0 accepts it into /var/lib/qubes/updates.
set -uo pipefail
W=/root/completion-20261212/r44-audit/r254
T=/tmp/r2
UPDATEVM=$(qubes-prefs updatevm)
QLOG=/var/log/qubes/qrexec.$UPDATEVM.log
U=/var/lib/qubes/updates
DEVEL=qubes-utils-libs-4.4.0-1.20.fc41.x86_64.rpm
R43=qubes-utils-libs-4.3.19-1.fc41.x86_64.rpm
UNSTABLE43=kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm
exec > >(tee $W/run.log) 2>&1

hdr() { echo; echo "=== $*"; }
mark() { wc -l < "$QLOG" 2>/dev/null || echo 0; }
since() {
    tail -n +"$(( $1 + 1 ))" "$QLOG" 2>/dev/null |
        grep -vE 'notifcation daemon|notification-proxy-server|RUST_BACKTRACE|^$' |
        sed 's/^/    qrexec log | /'
}
state() {
    local f
    echo "  $U/rpm: $(ls "$U/rpm" 2>/dev/null | tr '\n' ' ')"
    echo "  $U/repodata/repomd.xml: $([ -f "$U/repodata/repomd.xml" ] && echo present || echo absent)"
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
dom0_update() {
    local m rc
    m=$(mark)
    echo "  \$ qubes-dom0-update $*"
    timeout 1500 qubes-dom0-update "$@" > "$W/out" 2>&1; rc=$?
    grep -v '^[[:space:]]*$' "$W/out" | tail -n 12 | sed 's/^/    | /'
    echo "  exit: $rc"
    state
    since "$m"
}

hdr "environment"
echo "hostname: $(hostname)  boot_id: $(cat /proc/sys/kernel/random/boot_id)  date: $(date -u +%FT%TZ)"
echo "private nested lab r44 (Qubes OS R4.4 development, QEMU/KVM on lab host), KSM on at L0"
cat /etc/qubes-release
echo "updatevm: $UPDATEVM, template $(qvm-prefs "$UPDATEVM" template)"
rpm -q qubes-core-dom0-linux qubes-release rpm dnf5 xen-hypervisor qubes-utils-libs
echo "keys in dom0's RPM database:"
rpm -qa gpg-pubkey --qf '  %{VERSION}  %{SUMMARY}\n' | sort
echo "repositories and keys a normal update uses:"; grep -E '^\[|^enabled|^gpgkey' /etc/yum.repos.d/qubes-dom0.repo | paste - - - | sed 's/^/  /'
sha256sum /usr/bin/qubes-dom0-update /usr/libexec/qubes/qubes-receive-updates
echo "(main f2120f6: qubes-dom0-update 0ea4b821, qubes-receive-updates 7f251b8b)"
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"

hdr "setup: test packages and the stand-in download script in $UPDATEVM"
NV=$(qvm-prefs "$UPDATEVM" netvm)
if ! qvm-check -q --running "$NV" 2>/dev/null; then
    echo "  lab: $NV (HVM) does not boot under the current host load; the stand-in cases need no network, so $UPDATEVM runs without a NetVM for them (restored at the end)"
    qvm-shutdown --wait "$UPDATEVM" >/dev/null 2>&1; qvm-prefs "$UPDATEVM" netvm ''
fi
qvm-start --skip-if-running "$UPDATEVM"
qvm-run -q -u root "$UPDATEVM" "mkdir -p $T && chmod -R 777 $T"
for f in "$DEVEL" "$R43" "$UNSTABLE43" fake-download.sh; do vm "cat > $T/$f" < "$W/in/$f"; done
vm "chmod 755 $T/fake-download.sh; cd $T && sha256sum *.rpm fake-download.sh" | sed 's/^/  updatevm: /'

hdr "A (control): during qubes-dom0-update the UpdateVM sends a devel-signed package (the enabled repository's key)"
clean; fake_on; mode "$DEVEL"
dom0_update --clean --downloadonly -y

hdr "B: during qubes-dom0-update the UpdateVM sends an older R4.3-signed package (no enabled repository uses the R4.3 key)"
clean; fake_on; mode "$R43"
dom0_update --clean --downloadonly -y

hdr "C: during qubes-dom0-update the UpdateVM sends an R4.3 unstable-signed package (no enabled repository uses that key)"
clean; fake_on; mode "$UNSTABLE43"
dom0_update --clean --downloadonly -y

fake_off; clean
hdr "regression: normal download with the real UpdateVM script (reinstall of qubes-utils-libs, download only)"
if [ -n "$(qvm-prefs "$UPDATEVM" netvm)" ]; then
    dom0_update --clean --downloadonly -y --enablerepo=qubes-dom0-current-testing --action=reinstall qubes-utils-libs
else
    echo "  skipped: no network in the lab during this run ($UPDATEVM has no NetVM)"
fi
clean
qvm-shutdown --wait "$UPDATEVM" >/dev/null 2>&1; qvm-prefs "$UPDATEVM" netvm "$NV"; echo "  $UPDATEVM netvm restored: $(qvm-prefs "$UPDATEVM" netvm)"
rpm -q qubes-utils-libs kernel-latest-devel 2>&1 | sed 's/^/  installed: /'
echo "=== done $(date -u +%FT%TZ)"
