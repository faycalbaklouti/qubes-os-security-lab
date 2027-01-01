#!/bin/bash
# Shared helpers for the per-repository check scripts.
#
# Every check script takes one argument, a clone of the repository to test,
# prints one "CASE <name> PASS|FAIL" line per case and exits
#   0 if every case passed,
#   1 if a case failed,
#   2 if a check could not be built or started (this says nothing about the
#     code under test).
# Cases named fix-* fail on code without the patch. Cases named keep-* cover
# behaviour that must not change and pass either way.

set -o errexit
set -o nounset
set -o pipefail

cases_failed=0

## case_result NAME STATUS: record one case, STATUS is 0 for a pass
case_result() {
   if [ "$2" -eq 0 ]; then
      printf 'CASE %s PASS\n' "$1"
   else
      printf 'CASE %s FAIL\n' "$1"
      cases_failed=1
   fi
}

## abort_setup MESSAGE...: the check cannot run at all
abort_setup() {
   printf 'SETUP ERROR: %s\n' "$*" >&2
   exit 2
}

## compile_or_abort LABEL COMMAND...: run a compiler, show its messages only
## if it fails
compile_or_abort() {
   local label="$1" log
   shift
   log="$(mktemp)"
   if ! "$@" >"${log}" 2>&1; then
      cat -- "${log}" >&2
      rm -f -- "${log}"
      abort_setup "${label} does not compile"
   fi
   rm -f -- "${log}"
}

## forward the CASE lines of a program that prints them itself
run_case_program() {
   local out rc=0
   out="$("$@")" || rc=$?
   printf '%s\n' "${out}"
   if [ "${rc}" -ge 2 ]; then
      abort_setup "$1 exited with status ${rc}"
   fi
   if [ "${rc}" -eq 1 ]; then
      cases_failed=1
   fi
}

finish() {
   exit "${cases_failed}"
}
