LAB=if3; DIR=/srv/e2e/$LAB; VM=$DIR/vm
dom0_ssh() { ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
  -i /srv/e2e/lab1/vm/mux/id_ed25519 -o ProxyCommand="/srv/e2e/scripts/mux/serial-proxy.py $VM/dom0-ssh.sock" root@dom0 "$@"; }
