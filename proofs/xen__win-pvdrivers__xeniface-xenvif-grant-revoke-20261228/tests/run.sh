#!/bin/sh
# The four cases, then Part A. Prints the tool versions, one table per case and the Part A counts,
# and exits non-zero if any outcome differs from the case's expected table. Needs repo-xeniface and
# repo-xenvif from setup-repos.sh, gcc, clang, objdump and python3.
cd "$(dirname "$0")" || exit 2
status=0
echo "### tools"
gcc --version | head -1
clang --version | head -1
objdump --version | head -1
python3 --version
echo
echo "### headers"
./prepare_headers.sh ../repo-xenvif build/xenhdr || status=1
for c in cases/h1.py cases/h4a.py cases/h4a2.py cases/h4b.py; do
    echo
    echo "### $c"
    python3 runner.py "$c" || status=1
done
echo
echo "### Part A"
sh ./partA.sh || status=1
exit $status
