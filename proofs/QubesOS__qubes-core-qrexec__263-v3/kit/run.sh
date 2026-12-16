#!/bin/bash
# Run the repository's CI test commands on one git tree in the Fedora 41 test image.
# usage: ci/run.sh <commit-ish> <label> [suite|vim|fuzz|asan|pytest ARGS...]
set -u
L=.
rev=$1; label=$2; shift 2
mode=${1:-suite}; [ $# -gt 0 ] && shift
mkdir -p $L/logs /var/tmp/trees
t=/var/tmp/trees/$label; rm -rf "$t"; mkdir -p "$t"
git -C $L/repo archive "$rev" | tar -x -C "$t"
log=$L/logs/$label-$mode.log
{
  echo "== $(date -u +%FT%TZ) host $(hostname) tree $(git -C $L/repo rev-parse "$rev^{tree}") commit $(git -C $L/repo rev-parse "$rev") ($(git -C $L/repo log -1 --format=%s "$rev"))"
  echo "== image qrexec-ci-f41 ($(podman image inspect localhost/qrexec-ci-f41 --format '{{.Id}}' | cut -c1-12)), mode $mode $*"
} > "$log"
case $mode in
  suite) cmd='xvfb-run ./run-tests' ;;
  asan)  cmd='USE_ASAN=1 xvfb-run ./run-tests' ;;
  vim)   cmd='env TERM=dumb ./run-vim-tests' ;;
  fuzz)  cmd='make -C fuzz test' ;;
  pytest) cmd='xvfb-run ./run-tests' ;;
esac
args=""; for a in "$@"; do args="$args $(printf %q "$a")"; done
timeout -k 10 ${TMO:-1500} podman run --rm --name qrexec-$label-$mode --network=none -v "$t":/mnt/src:ro,Z --user tester localhost/qrexec-ci-f41 \
  bash -c "cat /opt/vchan-socket.rev | sed 's/^/vchan-socket /'; python3 --version; cp -a /mnt/src /tmp/src && cd /tmp/src && $cmd $args; echo EXIT=\$?" >> "$log" 2>&1
rc=$?
podman rm -f qrexec-$label-$mode >/dev/null 2>&1
case $rc in 124|137) echo "== TIMEOUT: still running after ${TMO:-1500} s, container removed" >> "$log" ;; esac
echo "== podman exit $rc" >> "$log"
echo "$label $mode: $(grep -E '^=+ .*(passed|failed|error).* =+$' "$log" | tail -1) $(grep -E '^EXIT=' "$log" | tail -1) podman=$rc log=$log"
