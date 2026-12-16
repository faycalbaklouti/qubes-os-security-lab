#!/bin/bash
# forum-guides T7b: guide 18987 (Nvidia proprietary driver installation), RPM Fusion section: packages built in an app qube are
# "transferred to dom0 ... and installed (using standard yum install /path/to/file)". Benign stand-in package, scriptlet only
# writes a marker. Transfer uses the documented copy-to-dom0 method (qvm-run --pass-io).
set -u
L=/root/completion-20261212/forum-guides/t7; cd $L
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
unsigned() { rpm -qa --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SIGPGP:pgpsig}\t%{RSAHEADER:pgpsig}\n' | awk -F'\t' '$2=="(none)" && $3=="(none)" {print $1}' | grep -v '^gpg-pubkey' ; }
echo "### self-check before: installed packages without any signature: [$(unsigned | tr '\n' ' ')]"
B=test-build
qvm-create -t fedora-44-xfce -l red $B --prop qrexec_timeout=600 >/dev/null 2>&1; qvm-start $B >/dev/null 2>&1; echo "build qube $B: $(qvm-ls --raw-data --fields STATE,NETVM $B)"
qvm-run -p $B 'cat > /home/user/u30-marker-1.0-1.noarch.rpm' < $L/u30-marker.rpm; echo "package placed in $B (stands in for the RPM Fusion kmod build output)"
qvm-run --pass-io $B 'cat /home/user/u30-marker-1.0-1.noarch.rpm' > $L/from-qube.rpm; echo "copied to dom0: $(sha256sum < $L/from-qube.rpm)"
echo "signature check of the file: $(rpm -K $L/from-qube.rpm)"
dnf5 --dump-main-config 2>/dev/null | grep -E '^(localpkg_gpgcheck|pkg_gpgcheck) '
dnf5 install -y $L/from-qube.rpm > $L/dnf-install.log 2>&1; echo "dnf5 install exit $?"; grep -iE 'signature|gpg|key|Installing|Complete|error' $L/dnf-install.log | head -8
echo "marker: $(cat /var/tmp/u30-marker-scriptlet-ran 2>&1)"
rpm -q u30-marker
echo "### self-check after install: installed packages without any signature: [$(unsigned | tr '\n' ' ')]"
dnf5 remove -y u30-marker > $L/dnf-remove.log 2>&1; echo "removed: exit $? ; $(rpm -q u30-marker 2>&1); marker after removal: $(ls /var/tmp/u30-marker-scriptlet-ran 2>&1)"
qvm-shutdown --wait $B; qvm-remove -f $B >/dev/null 2>&1; echo "removed $B: $(qvm-check $B 2>&1)"
echo '## done'
