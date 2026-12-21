#!/bin/bash
# t0-setup.sh - the harness copy of the original script, which the lanes run now.
set -u
. "$(dirname "$0")/lib.sh"
stamp "setup"
mkdir -p "$LOG"
sed -e "s|^RUN=\$K/run\$|RUN=$XENLAB_RUN|" -e 's|exec 9> "$RUN/.lock"|exec 9>> "$K/run/.lock"|' "$K/bin/xenlab" > "$OLD"
chmod 755 "$OLD"
echo "### The original script as a harness: its VMs' state in $XENLAB_RUN, and the kit's lock opened without truncating it"
run diff "$K/bin/xenlab" "$OLD"
run sha256sum "$K/bin/xenlab" /srv/qubes-lab/xenlab-fix/ORIG/bin/xenlab "$R1" "$NEW"
stamp "setup done"
