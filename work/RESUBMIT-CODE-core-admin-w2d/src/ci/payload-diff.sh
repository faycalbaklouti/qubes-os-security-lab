#!/bin/bash
# Compare a rebuilt qubes-core-dom0 RPM with the signed stock one: payload files, scriptlets, requirements.
# usage (container): payload-diff.sh <stock.rpm> <patched.rpm>
set -e
S=$1; P=$2
mkdir -p /tmp/s /tmp/p
(cd /tmp/s && rpm2cpio "$S" | cpio -idm --quiet)
(cd /tmp/p && rpm2cpio "$P" | cpio -idm --quiet)
echo "stock:   $(basename "$S") sha256 $(sha256sum "$S" | cut -d' ' -f1)"
echo "patched: $(basename "$P") sha256 $(sha256sum "$P" | cut -d' ' -f1)"
echo "files: stock $(cd /tmp/s && find . -type f | wc -l), patched $(cd /tmp/p && find . -type f | wc -l)"
echo "--- files only in one package"
diff <(cd /tmp/s && find . | sort) <(cd /tmp/p && find . | sort) || true
echo "--- files whose content differs (.pyc compared without its 16-byte header)"
cd /tmp/s
find . -type f | sort | while read -r f; do
    [ -f "/tmp/p/$f" ] || continue
    case "$f" in
        *.pyc) a=$(tail -c +17 "$f" | sha256sum); b=$(tail -c +17 "/tmp/p/$f" | sha256sum) ;;
        *.gz) a=$(zcat "$f" | sha256sum); b=$(zcat "/tmp/p/$f" | sha256sum) ;;
        *) a=$(sha256sum < "$f"); b=$(sha256sum < "/tmp/p/$f") ;;
    esac
    [ "$a" = "$b" ] || echo "$f"
done
echo "--- scriptlets"
diff <(rpm -qp --scripts "$S" 2>/dev/null) <(rpm -qp --scripts "$P" 2>/dev/null) && echo identical
echo "--- requires / provides / conflicts"
diff <(rpm -qp --requires --conflicts "$S" 2>/dev/null | sort) <(rpm -qp --requires --conflicts "$P" 2>/dev/null | sort) && echo identical
