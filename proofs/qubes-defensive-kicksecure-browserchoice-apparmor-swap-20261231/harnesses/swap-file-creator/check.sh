#!/bin/bash
# Runs swap-file-creator with a stand-in for the kernel's swap list.
#
#   check.sh TREE
#
# TREE is a checkout of swap-file-creator. The real script runs with stand-ins
# for swapon, swapoff, safe-rm, df, id, chown and the helper-scripts it sources.
# The stand-in swapon keeps a list of active files in a text file and, like the
# kernel, lists the canonical path of a file that was enabled through a symlink.
# Nothing is enabled in the real kernel. Prints "PASS:" and "FAIL:" lines.

TREE=$(cd "$1" && pwd)
SCRIPT="$TREE/usr/share/swap-file-creator/swap-file-creator"
RUN=$(mktemp -d /tmp/swap-check.XXXXXX)
trap 'rm -rf "$RUN"' EXIT
STUBS="$RUN/stubs"
HELPERS="$RUN/helpers/usr/libexec/helper-scripts"
mkdir -p "$STUBS" "$HELPERS" "$RUN/dir"
export LC_ALL=C

result() {
    if [ "$1" = 0 ]; then echo "PASS: $2"; else echo "FAIL: $2"; fi
}

cat > "$HELPERS/check_runtime.bsh" <<'EOF'
was_executed() { [ "$1" = "$0" ]; }
EOF
cat > "$HELPERS/strings.bsh" <<'EOF'
is_whole_number_int64() { [[ "$1" =~ ^[0-9]+$ ]]; }
EOF
cat > "$HELPERS/has.bsh" <<'EOF'
has() { command -v "$1" > /dev/null; }
EOF
cat > "$HELPERS/live-mode.sh" <<'EOF'
live_status_detected=false
EOF

cat > "$STUBS/swapon" <<'EOF'
#!/bin/bash
# Lists and enables swap files in $SWAP_STATE.
if [ "$#" = 0 ]; then
    echo 'NAME TYPE SIZE USED PRIO'
    while read -r f; do echo "$f file 1024K 0B -2"; done < "$SWAP_STATE"
elif [ "$1" = --noheadings ]; then
    while read -r f; do echo "$f 1M"; done < "$SWAP_STATE"
else
    readlink --canonicalize -- "$1" >> "$SWAP_STATE"
fi
EOF
cat > "$STUBS/swapoff" <<'EOF'
#!/bin/bash
echo "swapoff $*" >> "$SWAP_CALLS"
real=$(readlink --canonicalize -- "$1")
grep -vxF "$real" "$SWAP_STATE" > "$SWAP_STATE.new"
mv "$SWAP_STATE.new" "$SWAP_STATE"
EOF
cat > "$STUBS/safe-rm" <<'EOF'
#!/bin/bash
exec rm "$@"
EOF
cat > "$STUBS/df" <<'EOF'
#!/bin/bash
if [[ " $* " == *" --block-size=1 "* ]]; then
    echo 'Filesystem 1-blocks Used Available Capacity Mounted'
    echo "x 999999999999 1 $DF_FREE_BYTES 1% /"
else
    echo 'Filesystem 1024-blocks Used Available Capacity Mounted'
    echo 'x 999999999 1 999999999 1% /'
fi
EOF
cat > "$STUBS/id" <<'EOF'
#!/bin/bash
echo 0
EOF
printf '#!/bin/bash\nexit 0\n' > "$STUBS/chown"
printf '#!/bin/bash\necho 1\n' > "$STUBS/calculate-swap-size"
chmod 0755 "$STUBS"/*

export SWAP_STATE="$RUN/swaps" SWAP_CALLS="$RUN/calls"
export HELPER_SCRIPTS_PATH="$RUN/helpers"
export VERBOSE=true DO_PRE_CHECK=false ENOUGH_RAM=1 SWAPFILE_SIZE_CUSTOM_MB=1
export DF_FREE_BYTES=100000000000

run_script() {   # ACTION
    PATH="$STUBS:$PATH" bash "$SCRIPT" "$1" 2>&1
}
fresh() {
    : > "$SWAP_STATE"; : > "$SWAP_CALLS"
    rm -f "$RUN"/dir/*
    export SWAPFILE="$RUN/dir/swapfile"
}

# 1. stop with a swap file that SWAPFILE links to and that is in use
fresh
dd if=/dev/zero of="$RUN/dir/real-swap" bs=1M count=1 status=none
ln -s "$RUN/dir/real-swap" "$SWAPFILE"
echo "$RUN/dir/real-swap" > "$SWAP_STATE"
run_script stop > "$RUN/stop.log"
grep -q "^swapoff " "$SWAP_CALLS"
result "$?" "stop: a symlinked swap file that is in use is turned off"
[ ! -s "$SWAP_STATE" ]
result "$?" "stop: no swap file stays in use"
[ ! -e "$SWAPFILE" ]
result "$?" "stop: the symlink is removed"

# 2. stop with a regular swap file (must keep working)
fresh
dd if=/dev/zero of="$SWAPFILE" bs=1M count=1 status=none
echo "$SWAPFILE" > "$SWAP_STATE"
run_script stop > "$RUN/stop2.log"
grep -q "^swapoff " "$SWAP_CALLS" && [ ! -s "$SWAP_STATE" ] && [ ! -e "$SWAPFILE" ]
result "$?" "stop: a regular swap file in use is turned off and removed"

# 3. stop with a symlink to a file that is not in use
fresh
dd if=/dev/zero of="$RUN/dir/real-swap" bs=1M count=1 status=none
ln -s "$RUN/dir/real-swap" "$SWAPFILE"
run_script stop > "$RUN/stop3.log"
[ ! -s "$SWAP_CALLS" ] && [ ! -e "$SWAPFILE" ]
result "$?" "stop: a symlink to a file that is not in use is removed without swapoff"

# 4. start with a symlink to an existing 64 MiB file. do_stop() removes only the
# symlink, so the file behind it frees no space and must not count as
# reclaimable. 1 MiB swap file + 2 GiB headroom, free space short by 32 MiB.
fresh
dd if=/dev/zero of="$RUN/dir/real-swap" bs=1M count=64 status=none
ln -s "$RUN/dir/real-swap" "$SWAPFILE"
export DF_FREE_BYTES=$((2 * 1024 * 1024 * 1024 + 1048576 - 32 * 1048576))
run_script start > "$RUN/start4.log"
grep -q 'Insufficient free disk space' "$RUN/start4.log"
result "$?" "start: too little free space for a symlink to a 64 MiB file is refused"
grep -q '+ 0 reclaimable' "$RUN/start4.log"
result "$?" "start: a symlink to a 64 MiB file counts as 0 bytes of reclaimable space"
[ -L "$SWAPFILE" ] && [ "$(stat --format=%s "$RUN/dir/real-swap")" = 67108864 ]
result "$?" "start: the refused start keeps the symlink and the file behind it"
# With enough free space the start goes through and the size check runs.
export DF_FREE_BYTES=100000000000
run_script start > "$RUN/start4b.log"
grep -q 'created and enabled. OK.' "$RUN/start4b.log"
result "$?" "start: a symlink to a 64 MiB file is started when free space suffices"
grep -q 'size self-check was skipped' "$RUN/start4b.log"
result "$((! $?))" "start: the size check is not skipped for that symlink"

# 5. start with a symlink to a file that does not exist yet
fresh
ln -s "$RUN/dir/new-swap" "$SWAPFILE"
run_script start > "$RUN/start5.log"
grep -q 'created and enabled. OK.' "$RUN/start5.log"
result "$?" "start: the size check passes for a symlink to a new file"
grep -q 'size self-check was skipped' "$RUN/start5.log"
result "$((! $?))" "start: the size check of a symlinked swap file is not skipped"
[ -L "$SWAPFILE" ] && [ "$(wc -l < "$SWAP_STATE")" = 1 ]
result "$?" "start: the symlink stays and the file behind it is enabled"

# 6. start with a plain path (must keep working)
fresh
run_script start > "$RUN/start6.log"
grep -q 'created and enabled. OK.' "$RUN/start6.log" && [ "$(cat "$SWAP_STATE")" = "$SWAPFILE" ]
result "$?" "start: a plain SWAPFILE is created and enabled"
run_script start > "$RUN/start7.log"
grep -q 'created and enabled. OK.' "$RUN/start7.log" && [ "$(wc -l < "$SWAP_STATE")" = 1 ] && grep -q "^swapoff " "$SWAP_CALLS"
result "$?" "start: a second start turns the old swap file off first"
