#!/bin/bash
## Usage: systemcheck.sh <checkout>
## check_tor_running must not echo or follow what sits in the pid file.
set -o nounset
set -o pipefail

repo="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT

## The script reads a fixed path, so run a copy that points into the sandbox.
script="${work}/check_tor_running"
sed "s#/run/tor/tor.pid#${work}/tor.pid#g; s#/usr/bin/systemctl#/bin/true#g" \
   "${repo}/usr/libexec/systemcheck/check_tor_running" > "${script}"
chmod +x "${script}"

run() {
   out="$(bash "${script}" 2>&1)"
   rc=$?
}

status=0
expect() {
   local label="$1" want="$2"
   if [ "${rc}" = "${want}" ]; then
      printf 'PASS: %s (exit %s)\n' "${label}" "${rc}"
   else
      printf 'FAIL: %s (exit %s, wanted %s)\n' "${label}" "${rc}" "${want}"
      status=1
   fi
}

## Regression: a real running pid is still accepted.
printf '%s\n' "$$" > "${work}/tor.pid"
run; expect 'running pid accepted' 0

## Regression: a stale pid is still reported.
printf '%s\n' 999999999 > "${work}/tor.pid"
run; expect 'dead pid reported' 3

## Pid 0 would signal the whole process group.
printf '%s\n' 0 > "${work}/tor.pid"
run; expect 'pid 0 rejected' 2

printf '%s\n' -1 > "${work}/tor.pid"
run; expect 'pid -1 rejected' 2

## A symlink to a root-only file must not leak its content.
printf 'SECRET_LINE_ONE\nSECRET_LINE_TWO\n' > "${work}/secret"
rm -f -- "${work}/tor.pid"
ln -s -- "${work}/secret" "${work}/tor.pid"
run
if [[ "${out}" == *SECRET_LINE* ]]; then
   printf 'FAIL: pid file symlink target leaked into the output\n'
   status=1
else
   printf 'PASS: pid file symlink target not leaked\n'
fi

## Non-numeric content must not be echoed either.
rm -f -- "${work}/tor.pid"
printf 'SECRET_LINE_ONE\n' > "${work}/tor.pid"
run
if [[ "${out}" == *SECRET_LINE* ]]; then
   printf 'FAIL: pid file content leaked into the output\n'
   status=1
else
   printf 'PASS: pid file content not leaked\n'
fi
exit "${status}"
