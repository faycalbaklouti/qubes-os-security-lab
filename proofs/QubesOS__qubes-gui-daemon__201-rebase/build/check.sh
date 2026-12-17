#!/bin/bash
# check.sh <ref> <label> [asan]: -Werror build of every C target (make all BACKEND_VMM=xen), CI's black check, the mic unit tests; optional ASan+UBSan build of qubes-guid
set -uo pipefail
ref=$1 label=$2
d=$(mktemp -d); git -C /w/qubes-gui-daemon worktree add -q --detach "$d" "$ref"
cd "$d"
echo "== $label: $(git rev-parse HEAD) tree $(git rev-parse 'HEAD^{tree}') ($(git log -1 --format=%s))"
make all BACKEND_VMM=xen > /w/logs/make-$label.log 2>&1; rc=$?
echo "make all BACKEND_VMM=xen: exit $rc, compiler calls $(grep -c -E '(^| )gcc ' /w/logs/make-$label.log), warnings $(grep -c -E 'warning:' /w/logs/make-$label.log), errors $(grep -c -E 'error:' /w/logs/make-$label.log)"
black -l80 --diff --check --extend-exclude artifacts/ qubesguidaemon > /w/logs/black-$label.log 2>&1; echo "black -l80 --check qubesguidaemon: exit $? ($(tail -1 /w/logs/black-$label.log))"
PYTHONPATH=/w/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v > /w/logs/unittest-$label.log 2>&1; echo "unittest qubesguidaemon/tests: exit $? ($(tail -1 /w/logs/unittest-$label.log); $(grep -E '^Ran ' /w/logs/unittest-$label.log))"
if [ "${3:-}" = asan ]; then
  make -C gui-daemon clean > /dev/null
  make -C gui-daemon BACKEND_VMM=xen CFLAGS="-fsanitize=address,undefined -fno-omit-frame-pointer -fno-sanitize-recover=undefined" LDFLAGS="-fsanitize=address,undefined" > /w/logs/make-asan-$label.log 2>&1; rc=$?
  echo "ASan+UBSan build of qubes-guid: exit $rc, warnings $(grep -c -E 'warning:' /w/logs/make-asan-$label.log)"
  cp gui-daemon/qubes-guid /w/qubes-guid-asan-$label 2>/dev/null && echo "   asan binary: $(ldd /w/qubes-guid-asan-$label | grep -o -E 'lib(asan|ubsan)[^ ]*' | tr '\n' ' ')"
  ./gui-daemon/qubes-guid --help > /w/logs/asan-help-$label.log 2>&1; echo "   asan qubes-guid --help: exit $? ($(grep -- '--screensaver-name' /w/logs/asan-help-$label.log | sed 's/^ *//'))"
fi
cd /; git -C /w/qubes-gui-daemon worktree remove --force "$d"
