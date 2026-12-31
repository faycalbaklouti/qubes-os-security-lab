#!/bin/sh
# Before and after checks for the five repositories of this bundle.
# WORK is the directory that holds the five checkouts (each with the fix
# commits on top of origin/main) and the scratch trees "anaconda-src" and
# "src/is.tgz". Output goes to stdout, verification.log keeps a copy.
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
WORK=${WORK:-$HERE/../work}
WORK=$(cd "$WORK" && pwd)
export WORK
cd "$HERE/harnesses" || exit 2

status=0
section() { printf '\n##### %s\n' "$1"; }
run() { "$@" || status=1; }

section "harnesses: defect before, fixed after"
for h in h_openqa h_salt h_anaconda h_initial_setup h_installer; do
    run python3 "$h.py" 2>/dev/null
done

section "openqa-tests-qubesos: three-arm run of the new unit tests"
OQA=$WORK/openqa-tests-qubesos
T=$(mktemp -d "${TMPDIR:-/tmp}/oqa-arms.XXXXXX")
mkdir "$T/after" "$T/reverted"
git -C "$OQA" archive HEAD api extra-files tests unittests | tar -x -C "$T/after"
git -C "$OQA" archive HEAD api extra-files tests unittests | tar -x -C "$T/reverted"
git -C "$OQA" archive origin/main api extra-files tests | tar -x -C "$T/reverted"
echo "-- tests alone on the base sources (must fail)"
if (cd "$T/reverted" && python3 -m pytest -q unittests 2>&1 | tail -3); then :; fi
(cd "$T/reverted" && python3 -m pytest -q unittests >/dev/null 2>&1) && {
    echo "UNEXPECTED: tests pass on the base sources"; status=1; }
echo "-- tests with the fixes (must pass)"
(cd "$T/after" && python3 -m pytest -q unittests 2>&1 | tail -3)
(cd "$T/after" && python3 -m pytest -q unittests >/dev/null 2>&1) || {
    echo "UNEXPECTED: tests fail with the fixes"; status=1; }
rm -rf "$T"

section "syntax and lint of the changed files"
echo "-- perl -c (testapi stubs in harnesses/perl-stubs)"
for f in tests/update2_xen.pm tests/update_templates.pm; do
    (cd "$OQA" && perl -I "$HERE/harnesses/perl-stubs" -c "$f") 2>&1 || status=1
done
echo "-- python3 -m py_compile"
for f in api/gitlab_api.py extra-files/split_logs.py extra-files/convert_junit.py; do
    (cd "$OQA" && python3 -m py_compile "$f" && echo "$f ok") || status=1
done
python3 -m py_compile "$WORK/anaconda-src/pyanaconda/modules/users/installation.py" \
    && echo "pyanaconda/modules/users/installation.py ok" || status=1
python3 -m py_compile "$WORK/initial-setup-src/initial_setup/gui/spokes/setup_progress.py" \
    && echo "initial_setup/gui/spokes/setup_progress.py ok" || status=1
echo "-- sh -n, bash -n, shellcheck on scripts/rpm_verify"
INST=$WORK/qubes-installer-qubes-os
sh -n "$INST/scripts/rpm_verify" && echo "sh -n ok" || status=1
bash -n "$INST/scripts/rpm_verify" && echo "bash -n ok" || status=1
if command -v shellcheck >/dev/null 2>&1; then
    shellcheck "$INST/scripts/rpm_verify" && echo "shellcheck ok" || status=1
fi
echo "-- patch files apply to the base revisions"
for repo in openqa-tests-qubesos qubes-mgmt-salt-dom0-virtual-machines qubes-anaconda \
        qubes-initial-setup qubes-installer-qubes-os; do
    base=$(git -C "$WORK/$repo" rev-parse origin/main)
    D=$(mktemp -d "${TMPDIR:-/tmp}/apply.XXXXXX")
    git -C "$WORK/$repo" archive "$base" | tar -x -C "$D"
    (cd "$D" && git init -q && git add -A >/dev/null 2>&1 && for p in "$HERE"/patches/"$repo"/*.patch; do
        git -c user.name=check -c user.email=check@example.invalid apply -q --whitespace=nowarn --index "$p" || exit 1
    done) && echo "$repo: all patches apply" || status=1
    rm -rf "$D"
done

section "result"
if [ "$status" -eq 0 ]; then echo "ALL CHECKS AS EXPECTED"; else echo "SOME CHECKS FAILED"; fi
exit "$status"
