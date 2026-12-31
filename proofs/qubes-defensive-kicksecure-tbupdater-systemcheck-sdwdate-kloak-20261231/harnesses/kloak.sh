#!/bin/bash
## Usage: kloak.sh <checkout>
set -o nounset
set -o pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT
status=0

## systemd must understand every syscall filter in the unit.
## The exit code is not used: verify also complains that /usr/bin/kloak is
## not installed in this sandbox.
verify_output="$(systemd-analyze verify --man=no "${repo}/usr/lib/systemd/system/kloak.service" 2>&1)"
if warnings="$(grep -- 'System call .* is not known' <<< "${verify_output}")"; then
   printf 'FAIL: %s\n' "${warnings##*: }"
   status=1
else
   printf 'PASS: kloak.service syscall filters are all known to systemd\n'
fi

## device_supports_sensitive_events() reports the real error.
cp -a -- "${repo}/src" "${repo}/scripts" "${work}/"
mkdir -p "${work}/src"
(cd -- "${work}" && scripts/src-transform src/kloak.h.in /usr/bin && scripts/src-transform src/kloak.c.in)
# shellcheck disable=SC2046
if ! gcc -Wall -Wextra -Werror -fsanitize=address,undefined -g -I "${work}/src" \
   $(pkg-config --cflags libinput libevdev) "${here}/kloak_errno_harness.c" \
   -o "${work}/errno_harness" -lm -lrt $(pkg-config --libs libinput libevdev); then
   printf 'FAIL: harness did not compile\n'
   exit 1
fi
if "${work}/errno_harness"; then
   :
else
   status=1
fi
exit "${status}"
