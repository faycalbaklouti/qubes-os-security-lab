#!/bin/bash
# usage: ci.sh <git dir> <commit> <out dir> [pytest args...]
# Runs the repository's CI commands (.gitlab-ci.yml: checks:tests, checks:pylint,
# mypy, lint) on an exported copy of <commit> in the rcca-f41 container, so the
# worktrees stay clean. With pytest args only the tests run.
set -u
git_dir=$1; commit=$2; out=$3; shift 3
mkdir -p "$out" /var/tmp/rcca-ci
out=$(cd "$out" && pwd)
sha=$(git -C "$git_dir" rev-parse "$commit")
src=$(mktemp -d /var/tmp/rcca-ci/src.XXXXXX)
git -C "$git_dir" archive "$sha" | tar xf - -C "$src"
{
  echo "commit $sha tree $(git -C "$git_dir" rev-parse "$sha^{tree}")"
  echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "image $(podman image inspect localhost/rcca-f41 --format '{{.Id}}')"
} > "$out/env.txt"
if [ $# -gt 0 ]; then
  inner="QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests $* > /out/tests.log 2>&1; echo \"TESTS exit=\$?\""
else
  inner='
{ rpm -q python3 python3-pytest python3-coverage python3-mypy; python3 -m pylint --version | head -2; black --version | head -1; } > /out/versions.txt 2>&1
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec ./run-tests -q -p no:cacheprovider > /out/tests.log 2>&1; echo "TESTS exit=$?"
PYTHONPATH=test-packages:/opt/qubes-core-qrexec python3 -m pylint qubes > /out/pylint.log 2>&1; echo "PYLINT exit=$?"
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > /out/mypy.log 2>&1; echo "MYPY exit=$?"
black -l80 --diff --check --extend-exclude artifacts/ qubes > /out/black.log 2>&1; echo "BLACK exit=$?"
'
fi
nice -n 10 podman run --rm --network=none -v "$src":/work:Z -v "$out":/out:Z -w /work \
  localhost/rcca-f41 bash -c "$inner" > "$out/exit-codes.txt" 2>&1
echo "podman exit=$?" >> "$out/exit-codes.txt"
rm -rf "$src"
grep -E "^(FAILED|ERROR) " "$out/tests.log" | sed 's/ - .*//' | sort > "$out/failed-ids.txt"
cat "$out/exit-codes.txt"
grep -E "passed|failed" "$out/tests.log" | tail -1
echo "failed-or-error ids: $(wc -l < "$out/failed-ids.txt")"
