#!/bin/bash
# lab-only: copy files into the nested lab dom0: d0cp.sh SRC... DEST_DIR
VM=/srv/lab/vm
dest="${@: -1}"; set -- "${@:1:$(($#-1))}"
exec scp -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=40 -i "$VM/key/id_ed25519" \
  -o ProxyCommand="socat - UNIX-CONNECT:$VM/dom0-ssh.sock" "$@" "root@lab-dom0:$dest"
