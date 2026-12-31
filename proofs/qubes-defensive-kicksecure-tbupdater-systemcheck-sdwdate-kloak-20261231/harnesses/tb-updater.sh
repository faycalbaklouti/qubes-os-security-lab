#!/bin/bash
## Usage: tb-updater.sh <checkout>
## version-validator must not follow a symlink that version-parser left in
## place of its output file, whatever the exit code of version-parser, and
## must return normally for callers that run under "set -o errexit".
## The parser commands are scripts, so single quotes keep their "$3" literal.
# shellcheck disable=SC2016
set -o nounset
set -o pipefail

repo="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT

mkdir -p "${work}/helpers/usr/libexec/helper-scripts" "${work}/bin" "${work}/files"
log="${work}/spy.log"

## Minimal stand-ins for the helper-scripts library and tools that
## version-validator uses.
cat > "${work}/helpers/usr/libexec/helper-scripts/strings.bsh" <<'EOF'
stecho() { printf '%s\n' "$*"; }
check_is_not_empty_and_only_one_line() { return 0; }
EOF
cat > "${work}/helpers/usr/libexec/helper-scripts/has.bsh" <<'EOF'
has() { return 0; }
EOF

## Tools that read the parser output log every symlink they are handed.
spy() {
   local name="$1" status="$2"
   cat > "${work}/bin/${name}" <<EOF
#!/bin/bash
for arg in "\$@"; do
   if [ -L "\${arg}" ]; then printf '%s\n' "${name} read symlink \${arg}" >> "${log}"; fi
done
exit ${status}
EOF
   chmod +x "${work}/bin/${name}"
}
spy append 0
spy unicode-show 0
spy grep-find-unicode-wrapper 1
printf '#!/bin/bash\nexec cat -- "$@"\n' > "${work}/bin/stcat"
# shellcheck disable=SC2016
printf '#!/bin/bash\nshift; shift; printf "%%s" "$1"\n' > "${work}/bin/sanitize-string"
## Like Debian's safe-rm, pass every argument to rm unchanged.
printf '#!/bin/bash\nexec /bin/rm "$@"\n' > "${work}/bin/safe-rm"
# shellcheck disable=SC2016
printf '#!/bin/bash\nod -An -tx1 -- "$1"\n' > "${work}/bin/hexdump"
chmod +x "${work}/bin/stcat" "${work}/bin/sanitize-string" "${work}/bin/safe-rm" "${work}/bin/hexdump"

## Link text below the 20 byte cap, pointing at a larger file.
secret="$(mktemp -d -p /tmp x.XXXXXX)/s"
head -c 50000 /dev/zero | tr '\0' '1' > "${secret}"
trap 'rm -rf -- "${work}" "$(dirname -- "${secret}")"' EXIT
printf '{}\n' > "${work}/files/RecommendedTBBVersions"

status=0
## run_case <label> <parser commands> <parser exit code> <wanted version>
## The parser commands see the output file as "$3".
run_case() {
   local label="$1" body="$2" code="$3" want="$4" output
   : > "${log}"
   {
      printf '#!/bin/bash\n'
      printf '%s\n' "${body}"
      printf 'exit %s\n' "${code}"
   } > "${work}/fake-parser"
   chmod +x "${work}/fake-parser"
   ## The variables below are inputs and outputs of the sourced library.
   # shellcheck disable=SC2034,SC2154
   output="$(
      set -o errexit
      export PATH="${work}/bin:${PATH}" HELPER_SCRIPTS_PATH="${work}/helpers" TMPDIR=/tmp
      # shellcheck disable=SC1091
      source "${repo}/usr/libexec/tb-updater/version-validator"
      version_parser="${work}/fake-parser"
      RecommendedTBBVersions="${work}/files/RecommendedTBBVersions"
      tbbversion > "${work}/stdout" 2>&1
      printf 'returned=yes\n'
      printf 'version=%s\n' "${tbb_version_stripped}"
      if [[ "$(< "${work}/stdout")" == *'31 31 31'* ]]; then printf 'dumped=yes\n'; fi
   )"
   local ok=yes
   [ ! -s "${log}" ] || ok="no (symlink read: $(head -n 1 -- "${log}"))"
   [[ "${output}" != *'dumped=yes'* ]] || ok="no (target content dumped)"
   [[ "${output}" == *"version=${want}"* ]] || ok="no (version is not ${want})"
   [[ "${output}" == *'returned=yes'* ]] || ok="no (aborted before returning)"
   if [ "${ok}" = yes ]; then
      printf 'PASS: %s\n' "${label}"
   else
      printf 'FAIL: %s: %s\n' "${label}" "${ok}"
      status=1
   fi
}

link='rm -f -- "$3"; ln -s -- "'"${secret}"'" "$3"'
for code in 0 1 2 3 4; do
   run_case "symlinked output, parser exit ${code}" "${link}" "${code}" UNKNOWN
done
run_case 'deleted output, parser exit 0' 'rm -f -- "$3"' 0 UNKNOWN
run_case 'deleted output, parser exit 2' 'rm -f -- "$3"' 2 UNKNOWN
run_case 'directory as output, parser exit 0' 'rm -f -- "$3"; mkdir -- "$3"' 0 UNKNOWN
run_case 'symlink next to the output, parser exit 3' \
   'ln -s -- "'"${secret}"'" "$3  "' 3 UNKNOWN

## Regression: normal results are unchanged.
run_case 'valid version accepted' 'printf "14.0.2" > "$3"' 0 14.0.2
run_case 'parser failure on a regular file still rejected' ': > "$3"' 3 UNKNOWN
exit "${status}"
