#!/bin/bash
# asan.sh <ref> <label>: supporting build of qubes-guid with ASan and UBSan (not shipped); -Wno-error=stringop-truncation keeps a pre-existing warning visible without stopping the build
set -uo pipefail
ref=$1 label=$2
d=$(mktemp -d); git -C /w/qubes-gui-daemon worktree add -q --detach "$d" "$ref"; cd "$d"
make all BACKEND_VMM=xen > /dev/null 2>&1
make -C gui-daemon clean > /dev/null
make -C gui-daemon BACKEND_VMM=xen CFLAGS="-fsanitize=address,undefined -fno-omit-frame-pointer -fno-sanitize-recover=undefined -Wno-error=stringop-truncation" LDFLAGS="-fsanitize=address,undefined" > /w/logs/make-asan-$label.log 2>&1; rc=$?
echo "== $label $(git rev-parse HEAD) tree $(git rev-parse 'HEAD^{tree}'): ASan+UBSan build of qubes-guid: exit $rc, warnings $(grep -c -E 'warning:' /w/logs/make-asan-$label.log) ($(grep -o -E 'xside.c:[0-9]+:[0-9]+: warning: [^[]*\[[^]]*\]' /w/logs/make-asan-$label.log | sort -u | tr '\n' ' '))"
echo "   linked: $(ldd gui-daemon/qubes-guid | grep -o -E 'lib(asan|ubsan)[^ ]*' | tr '\n' ' ')"
ASAN_OPTIONS=detect_leaks=1 ./gui-daemon/qubes-guid --help > /w/logs/asan-help-$label.log 2>&1; echo "   ASan qubes-guid --help: exit $? ($(grep -- '--screensaver-name' /w/logs/asan-help-$label.log | sed 's/^ *//'); sanitizer reports: $(grep -c -E 'ERROR: AddressSanitizer|runtime error' /w/logs/asan-help-$label.log))"
ASAN_OPTIONS=detect_leaks=1 ./gui-daemon/qubes-guid -N test-qube -d 0 --screensaver-name a --screensaver-name b > /w/logs/asan-run-$label.log 2>&1; echo "   ASan qubes-guid without a qube (parse_cmdline, then fails to connect): exit $?, sanitizer reports: $(grep -c -E 'ERROR: AddressSanitizer|runtime error' /w/logs/asan-run-$label.log)"
cd /; git -C /w/qubes-gui-daemon worktree remove --force "$d"
