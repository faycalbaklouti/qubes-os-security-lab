set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
cat > $W/scripts/d0f <<'EOS'
#!/bin/bash
# d0f <lab> <script file on this host>: copy the script into that lab's dom0 and run it there (stdin closed)
LAB=${1:?lab}; F=${2:?script}; B=$(basename "$F")
CFG=/srv/e2e/$LAB/vm/mux/ssh_config
ssh -F $CFG dom0 'mkdir -p /root/adv20/run' < /dev/null || exit 97
scp -q -F $CFG "$F" dom0:/root/adv20/run/$B < /dev/null || exit 98
exec ssh -F $CFG dom0 "bash /root/adv20/run/$B" < /dev/null
EOS
chmod +x $W/scripts/d0f; echo ok
