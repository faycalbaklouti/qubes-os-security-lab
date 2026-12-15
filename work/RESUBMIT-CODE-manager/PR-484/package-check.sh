#!/bin/bash
set -euo pipefail
cd /srv/lanes/RESUBMIT-CODE-manager/scratch
mkdir -p rpms
head -1 /proc/sys/kernel/random/boot_id
date -u
podman run --rm -i --cpus=2 -v "$PWD/qubes-manager:/src:ro" -v "$PWD/rpms:/out" \
    localhost/rcm484-qmgr-rpm:f41 bash -es <<'BUILD'
set -euo pipefail
cd /src
rel=15f8d8e193098c703ccc703bbf59cc2861ac139f
head=0ae109fe3164d92704de8fc01ebdebf4de0180ca
git diff --exit-code "$rel" 55a87fe -- qubesmanager/clipboard.py
top=/tmp/build
mkdir -p "$top"/{SOURCES,BUILD,SPECS,RPMS,SRPMS}
name=qubes-manager-4.3.25
git archive --prefix="$name/" "$rel" | tar -xf - -C "$top"
git archive --prefix="$name/" "$head" qubesmanager/clipboard.py qubesmanager/tests/test_clipboard.py | tar -xf - -C "$top"
sha256sum "$top/$name"/qubesmanager/{clipboard.py,tests/test_clipboard.py}
tar -C "$top" -czf "$top/SOURCES/$name.tar.gz" "$name"
# 4.3 lists test_firewall_layout last rather than test_refused_calls.
entry=$(git show "$head:rpm_spec/qmgr.spec.in" | awk '/\/test_clipboard.py$/')
test -n "$entry"
awk -v entry="$entry" '
    /@CHANGELOG@/ {next}
    {sub(/@VERSION@/,"4.3.25"); sub(/@REL@/,"1.rcm484"); print}
    /\/test_firewall_layout.py$/ {print entry}
' "$top/$name/rpm_spec/qmgr.spec.in" > "$top/SPECS/test.spec"
rpmbuild --define "_topdir $top" -bb "$top/SPECS/test.spec"
rpm -qpl "$top"/RPMS/noarch/*.rpm | awk '/\/(test_)?clipboard.py$/'
cp "$top"/RPMS/noarch/*.rpm /out/
BUILD
test -s rpms/qubes-manager-4.3.25-1.rcm484.fc41.noarch.rpm
