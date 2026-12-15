#!/bin/bash
# Compare the file lists and file digests of the official 4.3.53 package, a control build of the unmodified
# v4.3.53 tag made with build-core-dom0.sh, and the patched build. usage: compare-rpms.sh (inside the container)
set -u
cd /w/rpms
dump() { rpm -qp --dump "$1" 2>/dev/null | awk '{print $1, $4, $5}' | sort; }
dump stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm > /tmp/stock.dump
dump ctl/qubes-core-dom0-4.3.53-1.ctl.fc41.noarch.rpm > /tmp/ctl.dump
dump pr999/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm > /tmp/pr999.dump
echo "files: official $(wc -l < /tmp/stock.dump), control build $(wc -l < /tmp/ctl.dump), patched build $(wc -l < /tmp/pr999.dump)"
echo "--- official vs control build: paths only in one of them"
diff <(cut -d' ' -f1 /tmp/stock.dump) <(cut -d' ' -f1 /tmp/ctl.dump) | grep '^[<>]' | head -20; echo "(end)"
echo "--- official vs control build: same path, different content, by kind"
join /tmp/stock.dump /tmp/ctl.dump | awk '$2 != $4 {print $1}' > /tmp/diff-stock-ctl
sed -e 's/.*\.pyc$/pyc (compiled Python)/' -e 's/.*\.py$/PY-SOURCE/' -e 's/.*\.[1-8]\.gz$/man page/' -e 's/.*\.html$/html doc/' -e 's,^/usr/share/doc/.*,doc file,' /tmp/diff-stock-ctl | sort | uniq -c
echo "--- official vs control build: Python sources that differ"; grep '\.py$' /tmp/diff-stock-ctl || echo none
echo "--- official vs control build: other files that differ (not .pyc)"; grep -v '\.pyc$' /tmp/diff-stock-ctl | head -20; echo "(end)"
echo "--- control build vs patched build: paths only in one of them"
diff <(cut -d' ' -f1 /tmp/ctl.dump) <(cut -d' ' -f1 /tmp/pr999.dump) | grep '^[<>]' | head; echo "(end)"
echo "--- control build vs patched build: files that differ, without the compiled .pyc files"
join /tmp/ctl.dump /tmp/pr999.dump | awk '$2 != $4 {print $1}' > /tmp/diff-ctl-pr999
grep -v '\.pyc$' /tmp/diff-ctl-pr999; echo "(and $(grep -c '\.pyc$' /tmp/diff-ctl-pr999) .pyc files)"
rpm --import /w/rpms/RPM-GPG-KEY-qubes-4.3-primary
echo "--- signatures (Qubes 4.3 key imported)"; rpm -K stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm ctl/*.rpm pr999/*.rpm 2>&1
