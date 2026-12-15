#!/bin/bash
# Runs inside the exp-u38-f41 container (Fedora 41, dom0's exact Qt/PyQt/Pango/GTK builds).
set -u
cd /work
echo "host=$(cat /etc/hostname) date=$(date -u +%FT%TZ)"
cat /versions.txt
echo
run() {
  local label=$1; shift
  echo "===== $label"
  echo "\$ $*"
  timeout 600 "$@" > "out/$label.log" 2>&1
  local rc=$?
  echo "exit=$rc"
  grep -E "^(qt|pango|direct|label|rendered|returned)|Invalid (read|write)|stack smashing|Segmentation|ERROR SUMMARY|Process terminating|Aborted|stack overflow|Stack overflow|AddressSanitizer|Can't extend stack" "out/$label.log" | head -12
  echo
}
mkdir -p out
export QT_QPA_PLATFORM=offscreen PYTHONMALLOC=malloc
VG="valgrind --error-exitcode=99 --num-callers=30"

run qt-label-control python3 qt_tests.py label-control benign-123x77
run qt-label-benign python3 qt_tests.py label benign-123x77
for t in cve-2025-10729-misplaced-pattern cve-2025-10728-recursive-pattern cve-2025-10728-cyclic-from-parent cve-2026-6210-line-as-marker; do
  run "qt-direct-$t" python3 qt_tests.py direct "$t"
  run "qt-label-$t" python3 qt_tests.py label "$t"
done
run qt-direct-cve-2025-10729-valgrind $VG python3 qt_tests.py direct cve-2025-10729-misplaced-pattern
run qt-label-cve-2025-10729-valgrind $VG python3 qt_tests.py label cve-2025-10729-misplaced-pattern
run qt-label-benign-valgrind $VG python3 qt_tests.py label benign-123x77

gcc -O0 -g -o pango_tests pango_tests.c $(pkg-config --cflags --libs pangocairo) 2> out/pango-build.log; echo "pango_tests build exit=$?"
run pango-901 ./pango_tests 901
run pango-902 ./pango_tests 902
run pango-901-valgrind $VG ./pango_tests 901
run pango-902-valgrind $VG ./pango_tests 902

Xvfb :99 -screen 0 1024x768x24 -nolisten tcp > out/xvfb.log 2>&1 &
XVFB=$!
sleep 2
export DISPLAY=:99
run gtk-benign python3 gtk_markup.py benign
run gtk-cve-2026-147323 python3 gtk_markup.py cve-2026-147323
run gtk-cve-2026-147323-valgrind $VG python3 gtk_markup.py cve-2026-147323
kill $XVFB
sha256sum out/*.log > out/SHA256SUMS
