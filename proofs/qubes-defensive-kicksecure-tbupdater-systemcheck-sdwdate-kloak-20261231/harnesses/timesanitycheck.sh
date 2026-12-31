#!/bin/bash
## Usage: timesanitycheck.sh <checkout>
## The AppArmor profile must load when no local override file exists.
set -o nounset
set -o pipefail

repo="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"

if [ -e /etc/apparmor.d/local/usr.bin.timesanitycheck ]; then
   printf 'FAIL: host already has a local override, cannot test its absence\n'
   exit 1
fi

if out="$(apparmor_parser --skip-kernel-load --skip-cache --Include "${repo}/etc/apparmor.d" \
   --Include /etc/apparmor.d --preprocess "${repo}/etc/apparmor.d/usr.bin.timesanitycheck" 2>&1 >/dev/null)"; then
   printf 'PASS: profile parses without a local override\n'
else
   printf 'FAIL: profile does not parse without a local override: %s\n' "${out}"
   exit 1
fi
