#!/bin/bash
## Usage: genmkfile.sh <checkout>
set -o nounset
set -o pipefail

repo="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
bump="${repo}/usr/share/genmkfile/version-bump-calculate"
status=0

check() {
   local input="$1" want="$2" got
   got="$(python3 "${bump}" "${input}" 2>&1)"
   if [ "${got}" = "${want}" ]; then
      printf 'PASS: %s -> %s\n' "${input}" "${got}"
   else
      printf 'FAIL: %s -> %s (wanted %s)\n' "${input}" "${got}" "${want}"
      status=1
   fi
}

## Parts above 9 are ordinary numbers, not a reason to carry.
check 1.10 1.11
check 1.15 1.16
check 2.10.9 2.11.0
check 1.99.9 1.100.0
## Unchanged behavior.
check 1.2.3 1.2.4
check 1.2.9 1.3.0
check 1.9 2.0
check 1.9.9 2.0.0
check 9.9 10.0
check 9 10
exit "${status}"
