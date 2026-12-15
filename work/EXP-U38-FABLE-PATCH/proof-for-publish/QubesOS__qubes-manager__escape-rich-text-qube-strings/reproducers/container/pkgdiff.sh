#!/bin/bash
# Compare the official and the rebuilt package: pkgdiff.sh <official.rpm> <patched.rpm>
set -eu
mkdir -p /tmp/pkg/official /tmp/pkg/patched
(cd /tmp/pkg/official && rpm2cpio "$1" | cpio -idm --quiet)
(cd /tmp/pkg/patched && rpm2cpio "$2" | cpio -idm --quiet)
cd /tmp/pkg
for p in "$1" "$2"; do
    echo "$(sha256sum "$p" | cut -d' ' -f1)  $(rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}' "$p" 2>/dev/null)"
done
echo '$ diff of the file lists (official vs patched package, __pycache__ left out):'
diff <(cd official && find . -type f | grep -v __pycache__ | sort) <(cd patched && find . -type f | grep -v __pycache__ | sort) || true
echo '$ files whose content differs:'
diff -rq -x __pycache__ official patched | sed -e 's,Files official/\([^ ]*\) and patched/[^ ]* differ,Files \1 differs,' || true
echo '$ diff -u of the python sources outside tests:'
diff -ru -x __pycache__ -x tests -x resources.py official/usr/lib/python3*/site-packages/qubesmanager patched/usr/lib/python3*/site-packages/qubesmanager | grep -E '^(diff |[-+][^-+])' || true
