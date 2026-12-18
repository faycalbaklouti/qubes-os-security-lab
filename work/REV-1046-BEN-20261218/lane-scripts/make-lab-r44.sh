#!/bin/bash
# REV-1046-BEN-20261218: lab r44 = qcow2 overlay on the stopped R4.4 image of PERF-855-BEN (/srv/e2e/p855/vm/p855.qcow2
# stays unmodified), as PERF-QUBESD-STARTUP-20261217 make-lab-pqs.sh did. Prints LAB_R44_READY.
set -euo pipefail
SRC=/srv/e2e/p855
DST=/srv/e2e/REV-1046-BEN-20261218/r44
if pgrep -f -- "-name qubes-p855 " >/dev/null; then echo "p855 is running, refusing to use it as a backing file"; exit 1; fi
NOTE="$SRC/IN-USE-AS-BACKING-FILE.REV-1046-BEN-20261218.txt"
mkdir -p "$DST/vm/mux"
chmod 700 "$DST/vm/mux"
[ -f "$DST/vm/r44.qcow2" ] || qemu-img create -q -f qcow2 -b "$SRC/vm/p855.qcow2" -F qcow2 "$DST/vm/r44.qcow2"
cp -n "$SRC/vm/mux/id_ed25519" "$SRC/vm/mux/id_ed25519.pub" "$SRC/vm/mux/known_hosts" "$DST/vm/mux/"
chmod 600 "$DST/vm/mux/id_ed25519"
sed -e "s#/srv/e2e/p855/vm/mux/#$DST/vm/mux/#g" -e "s#/srv/e2e/p855/vm/dom0-ssh.sock#$DST/vm/dom0-ssh.sock#" \
  "$SRC/vm/mux/ssh_config" > "$DST/vm/mux/ssh_config"
cat > "$NOTE" <<EOF
$(date -u +%FT%TZ) REV-1046-BEN-20261218: $DST/vm/r44.qcow2 is a qcow2 overlay on vm/p855.qcow2.
Do not boot p855 while $DST exists (writes to p855.qcow2 would corrupt the overlay); the lane removes the
overlay and this note when it is done.
EOF
qemu-img info "$DST/vm/r44.qcow2" | grep -E "^(image|backing file|virtual size|disk size)"
grep -n -E "IdentityFile|ProxyCommand|ControlPath|UserKnownHostsFile" "$DST/vm/mux/ssh_config"
echo LAB_R44_READY
