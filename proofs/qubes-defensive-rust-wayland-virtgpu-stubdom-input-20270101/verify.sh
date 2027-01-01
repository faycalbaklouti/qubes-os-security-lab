#!/bin/bash
## Usage: [REPOS_DIR=<directory with one clone per repository>] ./verify.sh
##
## For each repository in trees.json the script
##   1. clones the base commit and runs harnesses/<repository>.sh on it. Every
##      fix-* case must fail and every keep-* case must pass,
##   2. applies the patches with GNU patch (--fuzz=0) in a scratch copy,
##   3. applies them with "git am --committer-date-is-author-date" and compares
##      every commit hash and the tree hash with trees.json, and runs
##      "git diff --check" on every commit,
##   4. runs the same harness again. Every case must pass.
## The output goes to verification.log next to this script. The script writes
## it itself, so do not redirect its output into that file.
##
## Exit status 2 means that a check could not be built or started. Such a run
## says nothing about the patches.
set -o errexit
set -o nounset
set -o pipefail
set -o errtrace
shopt -s inherit_errexit

REPOS_DIR="${REPOS_DIR:-}"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
log="${here}/verification.log"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT

## "git am" takes the committer from the environment. The date comes from the
## patch, so the commit hashes come out the same on every machine.
export GIT_COMMITTER_NAME='faycalbaklouti'
export GIT_COMMITTER_EMAIL='133955468+faycalbaklouti@users.noreply.github.com'
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null

: > "${log}"
say() { printf '%s\n' "$*" | tee -a "${log}"; }
setup_error() { say "SETUP ERROR: $*"; exit 2; }
fail() { say "FAILED: $*"; exit 1; }
trees() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]][sys.argv[3]])' \
   "${here}/trees.json" "$1" "$2"; }

[ -n "${REPOS_DIR}" ] || setup_error "set REPOS_DIR to the directory with one clone per repository"

for tool in git gcc make python3 patch cargo rustc tar; do
   command -v "${tool}" >/dev/null || setup_error "${tool} is not installed"
done
cargo --version >/dev/null 2>&1 || setup_error "cargo does not run"
rustc --version >/dev/null 2>&1 || setup_error "rustc does not run"
say "tools: $(git --version), $(gcc --version | sed -n '1p'), $(python3 --version), $(patch --version | sed -n '1p')"
say "rust: $(cargo --version), $(rustc --version)"
say "system: $(uname -sr), running as uid $(id -u)"

## cases_of TEXT: the "CASE name PASS|FAIL" lines
cases_of() { printf '%s\n' "$1" | grep '^CASE ' || true; }

## run_harness REPO CLONE: run the checks, show their output, set harness_out
## and harness_rc
run_harness() {
   local repo="$1" clone="$2"
   harness_rc=0
   harness_out="$(CARGO_TARGET_DIR="${work}/target-${repo}" "${here}/harnesses/${repo}.sh" "${clone}" 2>&1)" || harness_rc=$?
   say "${harness_out}"
   if [ "${harness_rc}" -eq 2 ]; then
      setup_error "the checks for ${repo} could not be built or started"
   fi
}

## expect_cases TEXT PHASE: apply the fix-* / keep-* rules
expect_cases() {
   local text="$1" phase="$2" name verdict seen_fix=0
   while read -r _ name verdict; do
      case "${name}" in
         fix-*)
            seen_fix=1
            if [ "${phase}" = before ] && [ "${verdict}" != FAIL ]; then
               fail "${name} passes without the patches"
            elif [ "${phase}" = after ] && [ "${verdict}" != PASS ]; then
               fail "${name} fails with the patches"
            fi ;;
         keep-*)
            [ "${verdict}" = PASS ] || fail "${name} fails (${phase} the patches)" ;;
         *) fail "case ${name} is neither fix-* nor keep-*" ;;
      esac
   done <<< "$(cases_of "${text}")"
   [ "${seen_fix}" -eq 1 ] || fail "no fix-* case ran"
   return 0
}

repos="$(python3 -c 'import json,sys; print(*json.load(open(sys.argv[1])))' "${here}/trees.json")"
total_cases=0
for repo in ${repos}; do
   say ""
   say "== ${repo}"
   base="$(trees "${repo}" base)"
   clone="${work}/${repo}"
   [ -d "${REPOS_DIR}/${repo}" ] || setup_error "no clone of ${repo} in REPOS_DIR"
   git clone --quiet --no-checkout -- "${REPOS_DIR}/${repo}" "${clone}"
   git -C "${clone}" checkout --quiet -b fix/security-hardening "${base}" \
      || setup_error "base commit ${base} is not in the clone of ${repo}"
   say "base ${base} ($(trees "${repo}" audited_branch))"

   say "-- before the patches"
   run_harness "${repo}" "${clone}"
   [ "${harness_rc}" -eq 1 ] || fail "the checks for ${repo} pass without the patches"
   expect_cases "${harness_out}" before
   say "pre-fix FAIL (as expected)"

   say "-- patches with GNU patch, no fuzz"
   scratch="${work}/${repo}.scratch"
   mkdir "${scratch}"
   git -C "${clone}" archive "${base}" | tar -x -m -C "${scratch}"
   for patch_file in "${here}/patches/${repo}"/*.patch; do
      (cd "${scratch}" && patch -p1 --fuzz=0 --dry-run --quiet < "${patch_file}") \
         || fail "GNU patch --dry-run rejects $(basename -- "${patch_file}")"
      (cd "${scratch}" && patch -p1 --fuzz=0 --quiet < "${patch_file}") \
         || fail "GNU patch fails on $(basename -- "${patch_file}")"
      say "applied $(basename -- "${patch_file}")"
   done

   say "-- git am"
   git -C "${clone}" am --quiet --committer-date-is-author-date "${here}/patches/${repo}"/*.patch
   got_commits="$(git -C "${clone}" rev-list --reverse "${base}..HEAD" | tr '\n' ' ')"
   want_commits="$(python3 -c 'import json,sys; print(" ".join(json.load(open(sys.argv[1]))[sys.argv[2]]["commits"]), end=" ")' \
      "${here}/trees.json" "${repo}")"
   if [ "${got_commits}" != "${want_commits}" ]; then
      fail "commits differ: got ${got_commits}, want ${want_commits}"
   fi
   got_tree="$(git -C "${clone}" rev-parse 'HEAD^{tree}')"
   [ "${got_tree}" = "$(trees "${repo}" tree)" ] || fail "tree differs: got ${got_tree}"
   for commit in ${got_commits}; do
      git -C "${clone}" diff --check "${commit}^" "${commit}" || fail "git diff --check fails on ${commit}"
      say "commit ${commit} $(git -C "${clone}" log -1 --format=%s "${commit}")"
   done
   say "tree ${got_tree}"
   diff -r --exclude=.git -q -- "${scratch}" "${clone}" >/dev/null || fail "GNU patch and git am give different files"
   say "git am and GNU patch give the same files"

   say "-- after the patches"
   run_harness "${repo}" "${clone}"
   [ "${harness_rc}" -eq 0 ] || fail "the checks for ${repo} fail with the patches"
   expect_cases "${harness_out}" after
   total_cases=$((total_cases + $(cases_of "${harness_out}" | wc -l)))
   say "post-fix PASS"
done

say ""
say "${total_cases} cases ran in ${repos// /, }"
say "ALL CHECKS PASSED"
