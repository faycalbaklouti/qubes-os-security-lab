#!/bin/bash
# PERF-QUBESD-START-MORE-20261218: lab "pqm" on aws = qcow2 overlay on the stopped R4.4 lab image of PERF-855-BEN
# (/srv/e2e/p855/vm/p855.qcow2 stays unmodified), same method as PERF-QUBESD-STARTUP-20261217's make-lab-pqs.sh.
# usage: make-lab-pqm.sh   (idempotent; prints LAB_PQM_READY)
set -euo pipefail
SRC=/srv/e2e/p855
DST=/srv/e2e/pqm
if pgrep -f -- "-name qubes-p855 " >/dev/null; then echo "p855 is running, refusing to use it as a backing file"; exit 1; fi
mkdir -p "$DST/vm/mux" "$DST/scripts" "$DST/out"
if [ ! -f "$DST/vm/pqm.qcow2" ]; then
  qemu-img create -q -f qcow2 -b "$SRC/vm/p855.qcow2" -F qcow2 "$DST/vm/pqm.qcow2"
fi
cp -n "$SRC/vm/mux/id_ed25519" "$SRC/vm/mux/id_ed25519.pub" "$SRC/vm/mux/known_hosts" "$DST/vm/mux/"
chmod 600 "$DST/vm/mux/id_ed25519"
sed -e "s#/srv/e2e/p855/vm/mux/#$DST/vm/mux/#g" -e "s#/srv/e2e/p855/vm/dom0-ssh.sock#$DST/vm/dom0-ssh.sock#" \
  "$SRC/vm/mux/ssh_config" > "$DST/vm/mux/ssh_config"
sed -e "s#/srv/e2e/p855/vm/hvc1.sock#$DST/vm/hvc1.sock#" "$SRC/scripts/hvc1-exec.py" > "$DST/scripts/hvc1-exec.py"
cp "$SRC/scripts/boot-lab-p855.sh" "$DST/scripts/boot-lab-pqm.sh"
cat > "$SRC/IN-USE-AS-BACKING-FILE.txt" <<EOF
$(date -u +%FT%TZ) PERF-QUBESD-START-MORE-20261218: /srv/e2e/pqm/vm/pqm.qcow2 is a qcow2 overlay on vm/p855.qcow2.
Do not boot p855 while /srv/e2e/pqm exists (writes to p855.qcow2 would corrupt the overlay); the lane removes
/srv/e2e/pqm and this note when it is done.
EOF
qemu-img info "$DST/vm/pqm.qcow2" | grep -E "^(image|backing file|virtual size|disk size)"
grep -n -E "IdentityFile|ProxyCommand|ControlPath|UserKnownHostsFile" "$DST/vm/mux/ssh_config"
echo LAB_PQM_READY
