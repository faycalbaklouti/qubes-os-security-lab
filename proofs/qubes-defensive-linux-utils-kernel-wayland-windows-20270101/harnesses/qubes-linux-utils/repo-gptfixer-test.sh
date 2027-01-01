#!/bin/bash
# Runs the repository's own gptfixer/test.sh, which partitions a sparse image
# on loop devices and compares gptfix output with stored files. A private mount
# namespace with its own /dev gives it loop device nodes.
#
# usage: repo-gptfixer-test.sh CLONE
set -o errexit -o nounset -o pipefail

tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT
cp -r -- "$1/gptfixer" "${tmp}/gptfixer"
rm -f -- "${tmp}/gptfixer/gpt" "${tmp}/gptfixer/gpt.dep" "${tmp}/gptfixer/dummy.img"

[ "$(id -u)" -eq 0 ] || { echo "SETUP ERROR: needs root for loop devices" >&2; exit 2; }
command -v sudo >/dev/null || { echo "SETUP ERROR: test.sh needs sudo" >&2; exit 2; }

rc=0
# shellcheck disable=SC2016 # the inner script must expand its own variables
unshare --mount --propagation private -- bash -c '
set -o errexit
mount -t tmpfs none /dev
mknod -m 666 /dev/null c 1 3
mknod -m 666 /dev/zero c 1 5
mknod -m 666 /dev/urandom c 1 9
mknod /dev/loop-control c 10 237
for n in $(seq 0 255); do mknod "/dev/loop${n}" b 7 "${n}"; done
ln -s /proc/self/fd /dev/fd
ln -s /proc/self/fd/0 /dev/stdin
ln -s /proc/self/fd/1 /dev/stdout
ln -s /proc/self/fd/2 /dev/stderr
cd "$1"
bash ./test.sh
' bash "${tmp}/gptfixer" >"${tmp}/out" 2>&1 || rc=$?
if [ "${rc}" -ne 0 ]; then
   tail -n 20 "${tmp}/out" >&2
fi
printf 'CASE keep-repository-gptfixer-test-passes %s\n' "$([ "${rc}" -eq 0 ] && echo PASS || echo FAIL)"
[ "${rc}" -eq 0 ]
