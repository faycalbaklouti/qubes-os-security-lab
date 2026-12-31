#!/bin/bash
## Usage: anon-shared-build-apt-sources-tpo.sh <checkout>
## The maintainer script must not turn on shell tracing for the rest of the
## package installation.
set -o nounset
set -o pipefail

repo="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
postinst="${repo}/debian/anon-shared-build-apt-sources-tpo.postinst"

## Load tpo_keys_add() on its own, with the key installer replaced.
func="$(sed -n '/^tpo_keys_add() {$/,/^}$/p' "${postinst}")"
if [ -z "${func}" ]; then
   printf 'FAIL: tpo_keys_add not found\n'
   exit 1
fi

trace="$(bash -c '
   apt-key-install() { printf "%s\n" "apt-key-install called with $*"; }
   eval "$1"
   tpo_keys_add
   printf "%s\n" "xtrace=$-"
' _ "${func}" 2>&1)"

status=0
if [[ "${trace}" == *'+ '* ]] || [[ "${trace}" == *xtrace=*x* ]]; then
   printf 'FAIL: tpo_keys_add left shell tracing enabled\n'
   status=1
else
   printf 'PASS: tpo_keys_add does not enable shell tracing\n'
fi
exit "${status}"
