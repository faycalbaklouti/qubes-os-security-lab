#!/bin/bash
# Helper for the Rust harnesses, sourced after lib.sh.

## cargo_test_cases DIR FILTER [CARGO ARGS...]: run "cargo test FILTER" in DIR
## and print a CASE line for every test called fix_* or keep_*. A test called
## fix_some_name becomes the case fix-some-name. All other tests, the
## repository's own, make up the case keep-repository-unit-tests. A build error
## is a setup error, not a failed case.
cargo_test_cases() {
   local dir="$1" filter="$2" out rc=0 line name verdict seen=0 others=0 others_failed=0
   shift 2
   out="$(cd -- "${dir}" && cargo test --color never "$@" -- "${filter}" 2>&1)" || rc=$?
   if ! grep -q '^test result:' <<< "${out}"; then
      printf '%s\n' "${out}" >&2
      abort_setup "cargo test did not run any test in ${dir}"
   fi
   while read -r line; do
      case "${line}" in
         "test "*" ... ok") verdict=PASS ;;
         "test "*" ... FAILED") verdict=FAIL ;;
         *) continue ;;
      esac
      name="${line#test }"
      name="${name%% ...*}"
      name="${name##*::}"
      case "${name}" in
         fix_*|keep_*) ;;
         *)
            others=1
            [ "${verdict}" = PASS ] || others_failed=1
            continue ;;
      esac
      name="${name//_/-}"
      printf 'CASE %s %s\n' "${name}" "${verdict}"
      seen=1
      [ "${verdict}" = PASS ] || cases_failed=1
   done <<< "${out}"
   [ "${seen}" -eq 1 ] || abort_setup "no test matched ${filter}"
   if [ "${others}" -eq 1 ]; then
      case_result keep-repository-unit-tests "${others_failed}"
   fi
   return 0
}

## need_cargo: the Rust toolchain must be usable
need_cargo() {
   cargo --version >/dev/null 2>&1 || abort_setup "cargo does not work"
   rustc --version >/dev/null 2>&1 || abort_setup "rustc does not work"
}
