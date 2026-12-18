#!/bin/sh
# Shows what the advisory's commands for the GPU driver and the VMM option print.
# Sleeping Python processes stand in for QEMU: one with the option in key=value
# form, one with the same device in the JSON form that QEMU also accepts, and one
# with a command line as long as a real QEMU one, checked with COLUMNS=80 exported.
set -u
opt() { ps -ww -eo args | grep -c '[d]rm_native_context'; }
started() {
  i=0
  until ps -ww -p "$1" -o args= | grep -q '[d]rm_native_context'; do
    i=$((i + 1)); [ "$i" -gt 100 ] && { echo "stand-in $1 did not start"; exit 1; }
    sleep 0.1
  done
}
date -u +%FT%TZ
ps --version
echo "\$ cat /sys/class/drm/renderD*/device/uevent 2>/dev/null | grep -c '^DRIVER=amdgpu\$'    (this host has no GPU)"
cat /sys/class/drm/renderD*/device/uevent 2>/dev/null | grep -c '^DRIVER=amdgpu$'
echo "\$ ps -ww -eo args | grep -c '[d]rm_native_context'    (no such process)"
opt
python3 -c 'import time; time.sleep(60)' -device virtio-gpu-gl,hostmem=4G,blob=true,drm_native_context=on &
a=$!
started "$a"
echo "\$ ps -ww -eo args | grep -c '[d]rm_native_context'    (stand-in with drm_native_context=on)"
opt
python3 -c 'import time; time.sleep(60)' -device '{"driver":"virtio-gpu-gl","hostmem":4294967296,"blob":true,"drm_native_context":true}' &
b=$!
started "$b"
echo "\$ ps -ww -eo args | grep -c '[d]rm_native_context'    (and a second one in JSON form)"
opt
echo "\$ ps -ww -eo pid,args | grep '[d]rm_native_context'"
ps -ww -eo pid,args | grep '[d]rm_native_context'
kill "$a" "$b"
wait "$a" "$b" 2>/dev/null
echo "\$ ps -ww -eo args | grep -c '[d]rm_native_context'    (both stopped)"
opt
pad=$(head -c 3000 /dev/zero | tr '\0' x)
python3 -c 'import time; time.sleep(60)' -name "pad-$pad" -device virtio-gpu-gl,hostmem=4G,blob=true,drm_native_context=on &
c=$!
started "$c"
echo "(a stand-in whose command line has $(ps -ww -p "$c" -o args= | wc -c) bytes, with the option at its end; COLUMNS=80 exported)"
export COLUMNS=80
echo "\$ ps -eo args | grep -c '[d]rm_native_context'    (without -ww)"
ps -eo args | grep -c '[d]rm_native_context'
echo "\$ ps -ww -eo args | grep -c '[d]rm_native_context'"
opt
unset COLUMNS
kill "$c"
wait "$c" 2>/dev/null
echo "\$ ps -ww -eo args | grep -c '[d]rm_native_context'    (stopped)"
opt
exit 0
