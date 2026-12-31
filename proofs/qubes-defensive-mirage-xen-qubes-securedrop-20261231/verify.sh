#!/usr/bin/env bash
# Rebuilds every fix branch from the patches, checks that the commits and trees
# are the recorded ones, and runs each harness on the tree before and after the fix.
#
#   REPOS_DIR=<directory holding a clone of each repository> ./verify.sh
#
# Needs git, dune with OCaml (cstruct, lwt, logs, fmt, ipaddr, macaddr), bun, python3 and pytest.
set -euo pipefail

: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the clones of the repositories}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPOS_DIR="$(cd "$REPOS_DIR" && pwd)"

export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_COMMITTER_NAME=faycalbaklouti
export GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

die() { echo "FAIL: $*"; exit 1; }

# Lines of the form "R repo base", "C repo commit tree patch" and "A repo base"
manifest() {
  python3 - "$HERE/trees.json" <<'PY'
import json, sys
for name, repo in json.load(open(sys.argv[1]))["repos"].items():
    if repo.get("archived"):
        print("A", name, repo["base"])
        continue
    print("R", name, repo["base"])
    for c in repo["commits"]:
        print("C", name, c["commit"], c["tree"], c["patch"])
PY
}

clone_at() { # repo base dir
  git clone -q --no-checkout "$REPOS_DIR/$1" "$3"
  git -C "$3" checkout -q --detach "$2"
}

rebuild() {
  echo "== Rebuilding the fix branches from the patches"
  while read -r kind repo a b c; do
    case "$kind" in
      A)
        git -C "$REPOS_DIR/$repo" cat-file -e "$a^{commit}" || die "$repo: base $a is missing"
        echo "$repo: archived, consolidated into securedrop-client, 0 commits (base $a)"
        ;;
      R)
        clone_at "$repo" "$a" "$WORK/pre/$repo"
        clone_at "$repo" "$a" "$WORK/post/$repo"
        git -C "$WORK/post/$repo" am -q --committer-date-is-author-date "$HERE"/patches/"$repo"/*.patch
        git -C "$WORK/post/$repo" rev-list --reverse "$a..HEAD" > "$WORK/$repo.commits"
        n=0
        ;;
      C)
        n=$((n + 1))
        got_commit="$(sed -n "${n}p" "$WORK/$repo.commits")"
        got_tree="$(git -C "$WORK/post/$repo" rev-parse "$got_commit^{tree}")"
        [ "$got_commit" = "$a" ] || die "$repo patch $n: commit $got_commit, expected $a"
        [ "$got_tree" = "$b" ] || die "$repo patch $n: tree $got_tree, expected $b"
        echo "$repo $n: commit $got_commit tree $got_tree"
        ;;
    esac
  done < <(manifest)
  for repo in $(manifest | awk '$1 == "R" { print $2 }'); do
    [ "$(wc -l < "$WORK/$repo.commits")" -eq "$(manifest | awk -v r="$repo" '$1 == "C" && $2 == r' | wc -l)" ] \
      || die "$repo: unexpected number of commits"
  done
}

# A harness has to fail on the tree before the fix, with a failed check rather than a build error
expect_fail() {
  local name="$1"; shift
  local status=0
  "$@" > "$WORK/out.txt" 2>&1 || status=$?
  cat "$WORK/out.txt"
  [ "$status" -eq 1 ] || die "$name: expected exit status 1 before the fix, got $status"
  grep -q '^FAIL: ' "$WORK/out.txt" || die "$name: no failed check before the fix"
  ! grep -q 'harness did not build' "$WORK/out.txt" || die "$name: harness did not build"
  echo "-> $name before the fix: $(grep -c '^FAIL: ' "$WORK/out.txt") failed check(s), as expected"
}

expect_pass() {
  local name="$1"; shift
  "$@" > "$WORK/out.txt" 2>&1 || { cat "$WORK/out.txt"; die "$name: a check failed after the fix"; }
  cat "$WORK/out.txt"
  ! grep -q '^FAIL: ' "$WORK/out.txt" || die "$name: a check failed after the fix"
  echo "-> $name after the fix: $(grep -c '^PASS: ' "$WORK/out.txt") checks passed"
}

run_harnesses() {
  local h="$HERE/harnesses"
  for repo in mirage-net-xen mirage-qubes qubes-miragevpn; do
    echo
    echo "== $repo, before the fix"
    expect_fail "$repo" "$h/$repo/run.sh" "$WORK/pre/$repo"
    echo
    echo "== $repo, after the fix"
    expect_pass "$repo" "$h/$repo/run.sh" "$WORK/post/$repo"
  done
  echo
  echo "== securedrop-client and securedrop-workstation, before the fix"
  expect_fail securedrop "$h/securedrop/run.sh" "$WORK/pre/securedrop-client" "$WORK/pre/securedrop-workstation"
  echo
  echo "== securedrop-client and securedrop-workstation, after the fix"
  expect_pass securedrop "$h/securedrop/run.sh" "$WORK/post/securedrop-client" "$WORK/post/securedrop-workstation"
}

# The test added to securedrop-client proxy fails without the fix and passes with it
repository_tests() {
  local patch fix_free
  patch="$(python3 - "$HERE/trees.json" <<'PY'
import json, sys
repo = json.load(open(sys.argv[1]))["repos"]["securedrop-client"]
print(next(c["patch"] for c in repo["commits"] if "test the onion service origin" in c["subject"]))
PY
)"
  fix_free="$WORK/test-only/securedrop-client"
  clone_at securedrop-client "$(git -C "$WORK/pre/securedrop-client" rev-parse HEAD)" "$fix_free"
  git -C "$fix_free" apply "$HERE/$patch"
  echo
  echo "== securedrop-client proxy tests: new test without the fix"
  if (cd "$fix_free/proxy" && PYTEST_VERSION=1 python3 -m pytest -q -p no:cacheprovider tests/test_configure_onion_service.py); then
    die "the new proxy test passes without the fix"
  fi
  echo "-> fails without the fix, as expected"
  echo
  echo "== securedrop-client proxy tests: after the fix"
  (cd "$WORK/post/securedrop-client/proxy" && PYTEST_VERSION=1 python3 -m pytest -q -p no:cacheprovider tests/test_configure_onion_service.py) \
    || die "the proxy tests fail after the fix"
  echo
  echo "NOT RUN: app/src/main/datastore.test.ts needs the node_modules of the Electron project; the reply deletion is covered by the harness above"
}

main() {
  rebuild
  run_harnesses
  repository_tests
  echo
  echo "ALL CHECKS PASSED"
}

main 2>&1 | tee "$HERE/verification.log"
exit "${PIPESTATUS[0]}"
