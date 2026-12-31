#!/bin/bash
## Usage: REPOS_DIR=<directory with one clone per repository> ./verify.sh
##
## For each repository the script clones the base commit, runs the harness
## (it must fail), applies the patches with "git am", checks that the commit
## and tree hashes match trees.json, and runs the harness again (it must
## pass). Output goes to verification.log next to this script.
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

: > "${log}"
say() { printf '%s\n' "$*" | tee -a "${log}"; }
trees() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]][sys.argv[3]])' \
   "${here}/trees.json" "$1" "$2"; }

{
   say "tools: $(git --version), $(gcc --version | head -n 1), $(python3 --version), $(python3 -m pytest --version 2>&1 | head -n 1)"
   say "tools: $(systemd-analyze --version | head -n 1), $(apparmor_parser --version | head -n 1), $(shellcheck --version | sed -n 2p)"
} 2>&1

repos="$(python3 -c 'import json,sys; print(*json.load(open(sys.argv[1])))' "${here}/trees.json")"
for repo in ${repos}; do
   say ""
   say "== ${repo}"
   base="$(trees "${repo}" base)"
   clone="${work}/${repo}"
   git clone --quiet --no-checkout -- "${REPOS_DIR}/${repo}" "${clone}"
   git -C "${clone}" checkout --quiet -b fix/security-hardening "${base}"

   say "-- before the patches (base ${base})"
   if before="$("${here}/harnesses/${repo}.sh" "${clone}" 2>&1)"; then
      say "${before}"
      say "UNEXPECTED: harness passes without the patches"
      exit 1
   fi
   say "${before}"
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
