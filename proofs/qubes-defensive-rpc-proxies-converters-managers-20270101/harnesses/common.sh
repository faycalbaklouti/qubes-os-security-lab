## Shared helpers for the per-repository checks. Sourced, not run.
## A check script exits 0 when everything passes, 1 when a check fails and 2
## when it could not be set up (a missing module, a failed start).
: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the repository clones}"
PYTHON="${PYTHON:-python3}"
export PYTHONDONTWRITEBYTECODE=1 QT_QPA_PLATFORM=offscreen
RUN_PREFIX=()
core_path="${REPOS_DIR}/qubes-core-admin:${REPOS_DIR}/qubes-core-admin-client:${REPOS_DIR}/qubes-core-qrexec"

need_modules() {
   local module
   for module in "$@"; do
      "${PYTHON}" -c "import ${module}" 2>/dev/null || {
         echo "setup: ${PYTHON} cannot import ${module}" >&2
         exit 2
      }
   done
}

## run_tests <pytest arguments>: status 1 for failing tests, exit 2 for any other pytest problem
run_tests() {
   local rc=0
   "${RUN_PREFIX[@]}" "${PYTHON}" -m pytest -p no:cacheprovider -p no:warnings "$@" || rc=$?
   case "${rc}" in
      0) return 0 ;;
      1) return 1 ;;
      *) echo "setup: pytest exited with status ${rc}" >&2; exit 2 ;;
   esac
}

## run_script <script> <args>: same status convention as the scripts themselves
run_script() {
   local rc=0
   "$@" || rc=$?
   case "${rc}" in
      0) return 0 ;;
      1) return 1 ;;
      *) exit 2 ;;
   esac
}
