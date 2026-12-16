#!/bin/bash
# Runs in dom0 as root: records versions, then runs the cases for the stock,
# patched and reverted core.py, each with fresh stand-ins for ~ and /srv/salt.
set -euo pipefail
Q=${Q:-untrusted-src}
S=${S:-/var/tmp/qoh-e2e}
echo "=== Gizooyx/qubes-os-helper#2 end-to-end run ==="
date -u +"Date (UTC): %Y-%m-%dT%H:%M:%SZ"
cat /etc/qubes-release
echo "kernel: $(uname -r)"
xl info | grep xen_version
rpm -q tar qubes-core-dom0 qubes-core-admin-client python3 bash
echo "KSM in dom0: run=$(cat /sys/kernel/mm/ksm/run)"
echo "source qube: $Q ($(qvm-prefs $Q template), netvm='$(qvm-prefs $Q netvm)')"
qvm-run -p $Q 'cat /etc/fedora-release; command -v tar; /usr/bin/tar --version | head -1; rm -rf /home/user/received-*'
for v in ${VARIANTS:-stock patched reverted}; do
    echo
    echo "------------------------------------------------------------"
    echo "VARIANT: $v  core.py sha256 $(sha256sum $S/core/$v/core.py | cut -c1-16)  git blob $(cat $S/core/$v/blob)"
    echo "------------------------------------------------------------"
    rm -rf "${S:?}/$v"
    mkdir -p "$S/$v/home" "$S/$v/outside" "$S/$v/salt" "$S/$v/alias-home"
    echo "dom0's own .bashrc" > "$S/$v/home/.bashrc"
    echo "stand-in for dom0's shell history" > "$S/$v/alias-home/.bash_history"
    echo "# dom0's own top file" > "$S/$v/salt/top.sls"
    mkdir -p "$S/$v/salt/_foo" "$S/$v/salt/local-formula"
    : > "$S/$v/salt/_foo/clone.top"
    : > "$S/$v/salt/local-formula/clone.top"
    chown -R user:user "$S/$v" && chown -R root:root "$S/$v/salt"
    runuser -u user -- python3 "$S/harness/run_variant.py" "$v" "$S/core/$v/core.py" "$Q" "$S/$v"
done
echo
echo "=== END $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
