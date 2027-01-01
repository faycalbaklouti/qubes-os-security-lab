#!/bin/bash
## Usage: REPOS_DIR=<directory with one clone per repository> ./verify.sh
##
## For each repository in trees.json the script clones the base commit, runs
## the checks from harnesses/ (they must fail), applies the patches with
## "git am", compares the commit and tree hashes with trees.json, and runs the
## checks again (they must pass). Output goes to verification.log next to this
## script.
##
## The checks read a few headers of qubes-gui-common and qubes-linux-utils
## from harnesses/include, so REPOS_DIR does not have to hold those two.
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
   say "tools: $(git --version), $(gcc --version | head -n 1), $(python3 --version)"
   say "libraries: x11 $(pkg-config --modversion x11), xencontrol $(pkg-config --modversion xencontrol), libpulse $(pkg-config --modversion libpulse), libpng $(pkg-config --modversion libpng)"
   say "headers (harnesses/include): $(cd "${here}/harnesses/include" && sha256sum qubes-gui-protocol.h qubes-xorg-tray-defs.h qubes/pure.h | tr '\n' ' ')"
} 2>&1

repos="$(python3 -c 'import json,sys; print(*json.load(open(sys.argv[1])))' "${here}/trees.json")"
for repo in ${repos}; do
   say ""
   say "== ${repo}"
   base="$(trees "${repo}" base)"
   clone="${work}/${repo}"
   git clone --quiet --no-checkout -- "${REPOS_DIR}/${repo}" "${clone}"
   git -C "${clone}" checkout --quiet -b fix/security-hardening "${base}"
   want_commits="$(python3 -c 'import json,sys; print(" ".join(json.load(open(sys.argv[1]))[sys.argv[2]]["commits"]), end=" ")' "${here}/trees.json" "${repo}")"

   if [ -z "${want_commits// /}" ]; then
      ## nothing to patch: only the tree at the base commit is compared
      got_tree="$(git -C "${clone}" rev-parse 'HEAD^{tree}')"
      want_tree="$(trees "${repo}" tree)"
      if [ "${got_tree}" != "${want_tree}" ]; then
         say "MISMATCH tree: got ${got_tree}, want ${want_tree}"
         exit 1
      fi
      say "no commits, base ${base}"
      say "tree ${got_tree}"
      continue
   fi

   say "-- before the patches (base ${base})"
   rc=0
   before="$("${here}/harnesses/${repo}.sh" "${clone}" 2>&1)" || rc=$?
   say "${before}"
   if [ "${rc}" -eq 0 ]; then
      say "UNEXPECTED: checks pass without the patches"
      exit 1
   elif [ "${rc}" -eq 2 ]; then
      say "ABORT: the checks for ${repo} could not be built or started"
      exit 2
   fi
   say "pre-fix FAIL (as expected)"

   say "-- applying patches"
   git -C "${clone}" am --quiet --committer-date-is-author-date -- "${here}/patches/${repo}"/*.patch 2>&1 | tee -a "${log}"
   got_commits="$(git -C "${clone}" rev-list --reverse "${base}..HEAD" | tr '\n' ' ')"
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
