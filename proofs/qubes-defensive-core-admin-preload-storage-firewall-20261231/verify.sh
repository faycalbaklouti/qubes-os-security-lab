#!/bin/bash
## Usage: REPOS_DIR=<directory with one clone per repository> ./verify.sh
##
## For each repository in trees.json the script clones the base commit and
## runs the check from harnesses/ (it must fail), applies the patches with
## "git am", compares the commit and tree hashes with trees.json, and runs the
## check again (it must pass). A repository without commits is only compared
## with its recorded tree. REPOS_DIR also needs a qubes-core-qrexec clone,
## which the qubes-core-admin tests import. Output goes to verification.log
## next to this script.
set -o errexit
set -o nounset
set -o pipefail
set -o errtrace
shopt -s inherit_errexit

: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the repository clones}"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
log="${here}/verification.log"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT

## "git am" takes the committer from the environment. The date comes from the
## patch, so the commit hashes come out the same on every machine.
export GIT_COMMITTER_NAME='faycalbaklouti'
export GIT_COMMITTER_EMAIL='133955468+faycalbaklouti@users.noreply.github.com'
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export REPOS_DIR

: > "${log}"
say() { printf '%s\n' "$*" | tee -a "${log}"; }
trees() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]][sys.argv[3]])' \
   "${here}/trees.json" "$1" "$2"; }

say "tools: $(git --version), $(python3 --version), $(python3 -m pytest --version 2>&1 | head -n 1)"

repos="$(python3 -c 'import json,sys; print(*json.load(open(sys.argv[1])))' "${here}/trees.json")"
for repo in ${repos}; do
   say ""
   say "== ${repo}"
   base="$(trees "${repo}" base)"
   clone="${work}/${repo}"
   git clone --quiet --no-checkout -- "${REPOS_DIR}/${repo}" "${clone}"
   git -C "${clone}" checkout --quiet -b fix/security-hardening "${base}"

   if [ ! -e "${here}/patches/${repo}" ]; then
      got_tree="$(git -C "${clone}" rev-parse 'HEAD^{tree}')"
      if [ "${got_tree}" != "$(trees "${repo}" tree)" ]; then
         say "MISMATCH tree: got ${got_tree}, want $(trees "${repo}" tree)"
         exit 1
      fi
      say "no patches, base ${base}"
      say "tree ${got_tree}"
      continue
   fi

   say "-- before the patches (base ${base})"
   if before="$("${here}/harnesses/${repo}.sh" "${clone}" 2>&1)"; then
      say "${before}"
      say "UNEXPECTED: the checks pass without the patches"
      exit 1
   fi
   say "${before}"
   if ! grep -q '^repository unit tests: ok$' <<< "${before}"; then
      say "UNEXPECTED: the repository unit tests fail without the patches"
      exit 1
   fi
   say "pre-fix FAIL (as expected)"

   say "-- applying patches"
   git -C "${clone}" am --quiet --committer-date-is-author-date -- "${here}/patches/${repo}"/*.patch 2>&1 | tee -a "${log}"
   got_commits="$(git -C "${clone}" rev-list --reverse "${base}..HEAD" | tr '\n' ' ')"
   want_commits="$(python3 -c 'import json,sys; print(" ".join(json.load(open(sys.argv[1]))[sys.argv[2]]["commits"]), end=" ")' "${here}/trees.json" "${repo}")"
   if [ "${got_commits}" != "${want_commits}" ]; then
      say "MISMATCH commits: got ${got_commits}, want ${want_commits}"
      exit 1
   fi
   say "commits ${got_commits}"
   got_tree="$(git -C "${clone}" rev-parse 'HEAD^{tree}')"
   want_tree="$(trees "${repo}" tree)"
   if [ "${got_tree}" != "${want_tree}" ]; then
      say "MISMATCH tree: got ${got_tree}, want ${want_tree}"
      exit 1
   fi
   say "tree ${got_tree}"

   say "-- after the patches"
   "${here}/harnesses/${repo}.sh" "${clone}" 2>&1 | tee -a "${log}"
   say "post-fix PASS"
done

say ""
say "ALL CHECKS PASSED"
