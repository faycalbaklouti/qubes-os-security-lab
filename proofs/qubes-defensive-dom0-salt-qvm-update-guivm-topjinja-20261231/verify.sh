#!/bin/bash
# Re-checks the patch bundle against pristine upstream checkouts.
#
#   QUBES_REPOS_DIR=/path/with/the/five/upstream/clones ./verify.sh
#
# QUBES_REPOS_DIR must hold qubes-core-admin-client and the clones of the
# repositories listed in trees.json, at the base commits recorded there.
# Needs git, python3, jinja2 and PyYAML. Salt does not have to be installed.
set -euo pipefail

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-dom0-salt.XXXXXX)"
trap 'rm -rf -- "$RUN"' EXIT

export GIT_AUTHOR_NAME=verify GIT_AUTHOR_EMAIL=verify@example.invalid
export GIT_COMMITTER_NAME=verify GIT_COMMITTER_EMAIL=verify@example.invalid
export QUBES_CORE_ADMIN_CLIENT="$REPOS_DIR/qubes-core-admin-client"
export QUBES_MGMT_SALT_BASE="$RUN/qubes-mgmt-salt-base"
export VM_REPO="$RUN/qubes-mgmt-salt-dom0-virtual-machines"

json() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$OUT/trees.json" "$1"; }

run_tests() {
    if [ "$1" = qubes-mgmt-salt-dom0-virtual-machines ]; then
        python3 "$OUT/harnesses/test_virtual_machines_pillar.py"
    else
        python3 -m unittest discover -s tests -p 'test_*.py'
    fi
}

echo "== applying the patches"
for repo in $(json ' " ".join(d) '); do
    base="$(json "d['$repo']['base_commit']")"
    git clone -q "$REPOS_DIR/$repo" "$RUN/$repo"
    git -C "$RUN/$repo" checkout -q "$base"
    git -C "$RUN/$repo" am -q "$OUT"/patches/"$repo"/*.patch
    tree="$(git -C "$RUN/$repo" rev-parse 'HEAD^{tree}')"
    [ "$tree" = "$(json "d['$repo']['tree']")" ] || { echo "FAIL: tree of $repo differs"; exit 1; }
    echo "$repo: $(git -C "$RUN/$repo" rev-list --count "$base"..HEAD) commits, tree $tree"
done

fail=0
for repo in $(json ' " ".join(d) '); do
    base="$(json "d['$repo']['base_commit']")"
    cd "$RUN/$repo"
    echo
    echo "== $repo: with the fixes"
    if run_tests "$repo" 2>&1; then
        echo "result: pass"
    else
        echo "result: FAIL"; fail=1
    fi

    echo
    echo "== $repo: tests with the fixes taken out"
    fixed_list="$(git diff --name-only --diff-filter=M "$base" HEAD -- . ':!tests')"
    mapfile -t fixed <<< "$fixed_list"
    git checkout -q "$base" -- "${fixed[@]}"
    if run_tests "$repo" > "$RUN/prefix.log" 2>&1; then
        echo "result: UNEXPECTED PASS"; fail=1
    else
        grep -E '^(FAIL|ERROR|Ran|FAILED)' "$RUN/prefix.log" || true
        echo "result: fails without the fixes, as expected"
    fi
    git checkout -q HEAD -- "${fixed[@]}"
done

echo
if [ "$fail" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "SOME CHECKS FAILED"; exit 1; fi
