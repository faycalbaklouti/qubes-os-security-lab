#!/bin/bash
## Usage: REPOS_DIR=<directory with one clone per repository> ./verify.sh
##
## For each repository in trees.json the script clones the base commit and
## applies only the test commits with "git apply". The checks in harnesses/
## must fail then. It applies all patches with "git am", compares the commit
## and tree hashes with trees.json, and runs the checks again, which must
## pass. Output goes to verification.log next to this script.
##
## REPOS_DIR holds the clones named in trees.json. The Python checks also read
## unpatched clones of qubes-core-admin, qubes-core-admin-client,
## qubes-core-qrexec and qubes-linux-utils from REPOS_DIR. Optional variables:
## PYTHON (an interpreter that has the modules that the checks name) and RCC
## (the Qt resource compiler, for the qubes-manager forms).
##
## Exit status 2 means that a check could not be built or started. Such a run
## says nothing about the patches.
set -o errexit
set -o nounset
set -o pipefail
set -o errtrace
shopt -s inherit_errexit

: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the repository clones}"
export REPOS_DIR
export PYTHON="${PYTHON:-python3}"
for dep in qubes-core-admin qubes-core-admin-client qubes-core-qrexec qubes-linux-utils; do
   git -C "${REPOS_DIR}/${dep}" rev-parse --git-dir > /dev/null 2>&1 || {
      echo "setup: ${REPOS_DIR}/${dep} is not a clone of ${dep}" >&2
      exit 2
   }
done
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
field() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]][sys.argv[3]])' \
   "${here}/trees.json" "$1" "$2"; }
## the patch files whose commits trees.json lists as test commits
test_patches() {
   python3 - "${here}" "$1" <<'PY'
import glob, json, os, sys
here, repo = sys.argv[1:]
info = json.load(open(os.path.join(here, "trees.json")))[repo]
patches = sorted(glob.glob(os.path.join(here, "patches", repo, "*.patch")))
for sha, patch in zip(info["commits"], patches):
    if sha in info["tests"]:
        print(patch)
PY
}

say "tools: $(git --version), $("${PYTHON}" --version 2>&1), $(bash --version | head -n 1)"
for dep in qubes-core-admin qubes-core-admin-client qubes-core-qrexec qubes-linux-utils; do
   say "unpatched dependency ${dep}: $(git -C "${REPOS_DIR}/${dep}" rev-parse HEAD)"
done
say "modules: $("${PYTHON}" -m pip list 2>/dev/null | grep -iE '^(pytest|pytest-asyncio|pytest-qt|PyQt6|fido2|gbulb|qasync|tqdm|PyGObject|Jinja2) ' | tr -s ' ' | tr '\n' ',')"
say "gpg: $(gpg --version | head -n 1)"

repos="$(python3 -c 'import json,sys; print(*json.load(open(sys.argv[1])))' "${here}/trees.json")"
for repo in ${repos}; do
   say ""
   say "== ${repo}"
   base="$(field "${repo}" base)"
   clone="${work}/${repo}"
   git clone --quiet --no-checkout -- "${REPOS_DIR}/${repo}" "${clone}"
   git -C "${clone}" checkout --quiet -b fix/security-hardening "${base}"
   want_commits="$(python3 -c 'import json,sys; print(" ".join(json.load(open(sys.argv[1]))[sys.argv[2]]["commits"]), end=" ")' "${here}/trees.json" "${repo}")"

   say "-- before the fixes (base ${base})"
   while read -r patch; do
      [ -n "${patch}" ] || continue
      git -C "${clone}" apply -- "${patch}"
      say "applied only the test patch $(basename -- "${patch}")"
   done < <(test_patches "${repo}")
   rc=0
   before="$("${here}/harnesses/${repo}.sh" "${clone}" 2>&1)" || rc=$?
   say "${before}"
   if [ "${rc}" -eq 0 ]; then
      say "UNEXPECTED: the checks pass without the fixes"
      exit 1
   elif [ "${rc}" -ne 1 ]; then
      say "ABORT: the checks for ${repo} could not be built or started (status ${rc})"
      exit 2
   fi
   say "pre-fix FAIL (as expected)"
   git -C "${clone}" reset --quiet --hard
   git -C "${clone}" clean --quiet --force -d -x

   say "-- applying patches"
   git -C "${clone}" am --quiet --committer-date-is-author-date -- "${here}/patches/${repo}"/*.patch 2>&1 | tee -a "${log}"
   got_commits="$(git -C "${clone}" rev-list --reverse "${base}..HEAD" | tr '\n' ' ')"
   if [ "${got_commits}" != "${want_commits}" ]; then
      say "MISMATCH commits: got ${got_commits}, want ${want_commits}"
      exit 1
   fi
   say "commits ${got_commits}"
   got_tree="$(git -C "${clone}" rev-parse 'HEAD^{tree}')"
   want_tree="$(field "${repo}" tree)"
   if [ "${got_tree}" != "${want_tree}" ]; then
      say "MISMATCH tree: got ${got_tree}, want ${want_tree}"
      exit 1
   fi
   say "tree ${got_tree}"

   say "-- after the fixes"
   rc=0
   after="$("${here}/harnesses/${repo}.sh" "${clone}" 2>&1)" || rc=$?
   say "${after}"
   if [ "${rc}" -eq 2 ]; then
      say "ABORT: the checks for ${repo} could not be built or started"
      exit 2
   elif [ "${rc}" -ne 0 ]; then
      say "FAIL: the checks for ${repo} fail with the fixes (status ${rc})"
      exit 1
   fi
   say "post-fix PASS"
done

say ""
say "ALL CHECKS PASSED"
