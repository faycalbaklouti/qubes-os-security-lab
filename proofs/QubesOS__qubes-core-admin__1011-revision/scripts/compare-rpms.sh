#!/bin/bash
# Compare the file lists and file digests of two qubes-core-dom0 packages. usage: compare-rpms.sh <a.rpm> <b.rpm>
set -u
export LC_ALL=C
dump() { rpm -qp --dump "$1" 2>/dev/null | awk '{print $1, $4, $5}' | sort; }
dump "$1" > /tmp/a.dump; dump "$2" > /tmp/b.dump
echo "A: $(basename $1) ($(wc -l < /tmp/a.dump) files)"
echo "B: $(basename $2) ($(wc -l < /tmp/b.dump) files)"
echo "--- paths in only one of them"
diff <(cut -d' ' -f1 /tmp/a.dump) <(cut -d' ' -f1 /tmp/b.dump) | grep '^[<>]' | head -20; echo "(end)"
join /tmp/a.dump /tmp/b.dump | awk '$2 != $4 {print $1}' > /tmp/differ
echo "--- same path, different content, by kind"
sed -e 's/.*\.pyc$/pyc (compiled Python)/' -e 's/.*\.py$/PY-SOURCE/' -e 's/.*\.[1-8]\.gz$/man page/' -e 's/.*\.html$/html doc/' -e 's,^/usr/share/doc/.*,doc file,' /tmp/differ | sort | uniq -c
echo "--- files that differ, without .pyc"
grep -v '\.pyc$' /tmp/differ | head -40; echo "(end; plus $(grep -c '\.pyc$' /tmp/differ) .pyc files)"
