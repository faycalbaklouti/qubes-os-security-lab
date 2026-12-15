#!/bin/bash
# usage: payload-diff.sh <dir A> <dir B>: per subpackage, the files whose content differs between two builds
set -euo pipefail
a=$1; b=$2
for pa in "$a"/anaconda-*.rpm; do
  n=$(basename "$pa"); case "$n" in *debuginfo*|*debugsource*|*.src.rpm) continue;; esac
  pb="$b/$n"
  ta=$(mktemp -d); tb=$(mktemp -d)
  (cd "$ta" && rpm2cpio "$pa" | cpio -idm --quiet 2>/dev/null)
  (cd "$tb" && rpm2cpio "$pb" | cpio -idm --quiet 2>/dev/null)
  d=$(diff -rq --no-dereference "$ta" "$tb" 2>&1 | grep -v -E '\.pyc differ$|/\.build-id' | sed "s|$ta|A|g; s|$tb|B|g" || true)
  nfa=$(rpm -qpl --nosignature "$pa" | wc -l); nfb=$(rpm -qpl --nosignature "$pb" | wc -l)
  echo "== $n: files A=$nfa B=$nfb"
  [ -n "$d" ] && echo "$d" || echo "   no content difference (ignoring .pyc timestamps)"
  rm -rf "$ta" "$tb"
done
