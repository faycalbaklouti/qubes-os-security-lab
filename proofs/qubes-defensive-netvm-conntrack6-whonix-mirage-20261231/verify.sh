#!/bin/bash
## Verify the patch bundle: apply every patch series to a fresh clone of its
## repository at the audited base commit, check the resulting trees against
## trees.json, and run the tests in three arms (tests on the base fail, tests
## with the fix pass).
##
## Usage: QUBES_REPOS_DIR=/path/to/checkouts ./verify.sh
## QUBES_REPOS_DIR holds qubes-core-admin, qubes-core-agent-linux,
## qubes-core-qrexec, whonix-firewall and qubes-mirage-firewall, and
## optionally helper-scripts (otherwise it is cloned from GitHub).
## The whonix-firewall check needs root (chroot in a private mount namespace).
set -o errexit -o nounset -o pipefail

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-net-whonix-mirage.XXXXXX)"
export GIT_COMMITTER_NAME=bundle-verify
export GIT_COMMITTER_EMAIL=bundle-verify@example.invalid
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null

failures=0
skipped=0

cleanup() {
  case "${RUN}" in
    /tmp/verify-net-whonix-mirage.*) rm -rf -- "${RUN}" ;;
  esac
}
trap cleanup EXIT

say() { printf '%s\n' "$*"; }

check() {
  ## check LABEL EXPECT(pass|fail) COMMAND...: run COMMAND, compare its status.
  local label="$1" expect="$2" status=0
  shift 2
  "$@" > "${RUN}/step.log" 2>&1 || status=$?
  if { [ "${expect}" = pass ] && [ "${status}" -eq 0 ]; } ||
    { [ "${expect}" = fail ] && [ "${status}" -ne 0 ]; }; then
    say "PASS: ${label} (expected ${expect}, exit ${status})"
  else
    say "FAIL: ${label} (expected ${expect}, exit ${status})"
    tail -n 20 "${RUN}/step.log"
    failures=$((failures + 1))
  fi
}

show() {
  ## show PATTERN: print the decisive lines of the last step log.
  grep -E -- "$1" "${RUN}/step.log" | sed 's/^/    /' || true
}

json() {
  ## json REPO KEY: read a value from trees.json.
  python3 - "${OUT}/trees.json" "$1" "$2" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
print(data[sys.argv[2]][sys.argv[3]])
PY
}

prepare() {
  ## prepare REPO TESTFILES...: clone REPO at the base commit, apply the
  ## patches, check the tree, and add a worktree "REPO-basetests" with the
  ## base sources and only the test files of the patched tree.
  local repo="$1" base tree head_tree
  shift
  base="$(json "${repo}" base)"
  tree="$(json "${repo}" head_tree)"
  git clone --quiet --no-checkout "${REPOS_DIR}/${repo}" "${RUN}/${repo}"
  git -C "${RUN}/${repo}" remote remove origin
  git -C "${RUN}/${repo}" checkout --quiet --detach "${base}"
  git -C "${RUN}/${repo}" worktree add --quiet --detach "${RUN}/${repo}-basetests" "${base}"
  git -C "${RUN}/${repo}" -c commit.gpgsign=false am --quiet "${OUT}"/patches/"${repo}"/*.patch
  head_tree="$(git -C "${RUN}/${repo}" rev-parse 'HEAD^{tree}')"
  if [ "${head_tree}" = "${tree}" ]; then
    say "PASS: ${repo}: patched tree ${head_tree} matches trees.json"
  else
    say "FAIL: ${repo}: patched tree ${head_tree}, trees.json has ${tree}"
    failures=$((failures + 1))
  fi
  if [ "$#" -gt 0 ]; then
    git -C "${RUN}/${repo}-basetests" checkout --quiet "$(git -C "${RUN}/${repo}" rev-parse HEAD)" -- "$@"
  fi
}

say "== Commit hygiene"
if grep -rIl -i -E '^Co-authored-by:' "${OUT}/patches" > /dev/null; then
  say "FAIL: a patch has a Co-authored-by trailer"
  failures=$((failures + 1))
else
  say "PASS: no Co-authored-by trailer in any patch"
fi
if grep -rh '^From: ' "${OUT}/patches" | sort -u | grep -v -x 'From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>' > /dev/null; then
  say "FAIL: a patch has another author"
  failures=$((failures + 1))
else
  say "PASS: every patch is authored by faycalbaklouti"
fi

say ""
say "== qubes-core-agent-linux: is_blocked with uncompressed conntrack IPv6"
prepare qubes-core-agent-linux qubesagent/test_firewall.py
run_agent_tests() { (cd "$1" && PYTHONPATH=test-packages python3 -m unittest qubesagent.test_firewall); }
check "tests on the base sources" fail run_agent_tests "${RUN}/qubes-core-agent-linux-basetests"
show '^(FAIL:|Ran |FAILED|OK)'
check "tests with the fix" pass run_agent_tests "${RUN}/qubes-core-agent-linux"
show '^(Ran |FAILED|OK)'

say ""
say "== qubes-core-admin: network entries when netvm changes"
prepare qubes-core-admin qubes/tests/vm/mix/net.py
export QUBES_TEST=1
export PYTHONPATH="test-packages:${REPOS_DIR}/qubes-core-qrexec"
for tree in qubes-core-admin qubes-core-admin-basetests; do
  (cd "${RUN}/${tree}" && python3 setup.py egg_info --egg-base test-packages > /dev/null 2>&1)
done
run_admin_tests() { (cd "$1" && python3 -m pytest -q -p no:cacheprovider qubes/tests/vm/mix/net.py); }
check "tests on the base sources" fail run_admin_tests "${RUN}/qubes-core-admin-basetests"
show '^(FAILED|[0-9]+ (passed|failed))'
check "tests with the fixes" pass run_admin_tests "${RUN}/qubes-core-admin"
show '^[0-9]+ (passed|failed)'
if command -v black > /dev/null; then
  check "black -l80 on the changed files" pass black -l80 --check \
    "${RUN}/qubes-core-admin/qubes/vm/mix/net.py" \
    "${RUN}/qubes-core-admin/qubes/vm/qubesvm.py" \
    "${RUN}/qubes-core-admin/qubes/tests/vm/mix/net.py"
else
  say "SKIP: black is not installed"
  skipped=$((skipped + 1))
fi
unset QUBES_TEST PYTHONPATH

say ""
say "== whonix-firewall: timesync-fail-closed rule order"
prepare whonix-firewall tests/test_firewall_dry_run.sh
if [ "$(id -u)" -ne 0 ]; then
  say "SKIP: the dry-run suite needs root"
  skipped=$((skipped + 1))
else
  helper="${REPOS_DIR}/helper-scripts"
  if [ ! -d "${helper}" ]; then
    git clone --quiet --depth 1 https://github.com/Kicksecure/helper-scripts.git "${RUN}/helper-scripts"
    helper="${RUN}/helper-scripts"
  fi
  run_dryrun() { "${OUT}/harnesses/run-dryrun-tests.sh" "$1" "${helper}" "$2"; }
  check "dry-run suite, base sources with the new assertions" fail run_dryrun "${RUN}/whonix-firewall-basetests" "${RUN}/nft-base"
  show 'FAIL:|Results:'
  check "dry-run suite with the fixes" pass run_dryrun "${RUN}/whonix-firewall" "${RUN}/nft-head"
  show 'Results:'
  for name in gateway-timesync workstation-timesync cli-mode-timesync; do
    check "committed test-output/new/${name}.nft equals the generated script" pass \
      cmp -- "${RUN}/whonix-firewall/test-output/new/${name}.nft" "${RUN}/nft-head/${name}.nft"
  done
fi

say ""
say "== qubes-mirage-firewall: client restart that reuses an IP address"
prepare qubes-mirage-firewall
check_mirage() {
  local label="$1" tree="$2" noguard="$3" guard="$4"
  "${OUT}/harnesses/client-eth-check.sh" "${tree}" > "${RUN}/mirage.log" 2>&1 || true
  if grep -q "^RESULT noguard: ${noguard}" "${RUN}/mirage.log" && grep -q "^RESULT guard: ${guard}" "${RUN}/mirage.log"; then
    say "PASS: ${label}"
  else
    say "FAIL: ${label}"
    failures=$((failures + 1))
  fi
  grep '^RESULT' "${RUN}/mirage.log" | sed 's/^/    /'
}
check_mirage "base: the old client is evicted, or an assertion fails" "${RUN}/qubes-mirage-firewall-basetests" FAIL FAIL
check_mirage "fixed: a dead client is never registered (guard = Dispatcher.add_client cancels the wait)" "${RUN}/qubes-mirage-firewall" FAIL PASS
check "dispatcher.ml parses" pass ocamlfind ocamlopt -stop-after parsing "${RUN}/qubes-mirage-firewall/dispatcher.ml"

say ""
if [ "${failures}" -eq 0 ]; then
  say "ALL CHECKS PASSED (${skipped} skipped)"
else
  say "${failures} CHECK(S) FAILED (${skipped} skipped)"
  exit 1
fi
