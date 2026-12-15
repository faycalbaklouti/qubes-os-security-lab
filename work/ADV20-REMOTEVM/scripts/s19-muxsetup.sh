set -u
W=/srv/qubes-lab/runs/ADV20-REMOTEVM
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
for LAB in adv20a adv20b; do
  VM=/srv/e2e/$LAB/vm; D=$VM/mux
  mkdir -p -m 700 $D
  cp -p /srv/e2e/lab1/vm/mux/id_ed25519 /srv/e2e/lab1/vm/mux/id_ed25519.pub /srv/e2e/lab1/vm/mux/known_hosts $D/
  sed "s#/srv/e2e/lab1/#/srv/e2e/$LAB/#g; s#proxy.sh lab1#proxy.sh $LAB#" /srv/e2e/lab1/vm/mux/ssh_config > $D/ssh_config
  chmod 600 $D/ssh_config
  echo "== $LAB key injection"
  python3 /srv/e2e/scripts/dom0-exec.py $VM/hvc1.sock "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl start sshd && systemctl is-active sshd && cat /proc/sys/kernel/random/boot_id && hostname" 90
  echo "rc=$?"
  if ! pgrep -f "mux/master.sh $LAB" >/dev/null; then
    setsid nohup /srv/e2e/scripts/mux/master.sh $LAB >> $D/master.log 2>&1 < /dev/null &
  fi
done
sleep 12
for LAB in adv20a adv20b; do
  echo "== $LAB via mux"
  MUX_WAIT=60 timeout 120 ssh -F /srv/e2e/$LAB/vm/mux/ssh_config dom0 'echo boot_id $(cat /proc/sys/kernel/random/boot_id); hostname; uptime' 2>&1 | tail -4
  tail -n 3 /srv/e2e/$LAB/vm/mux/master.log
done
cat > $W/scripts/d0 <<'EOS'
#!/bin/bash
# d0 <lab> : run the script given on stdin in that lab's dom0 (root), through the lab's SSH master
LAB=${1:?lab}; shift
exec ssh -F /srv/e2e/$LAB/vm/mux/ssh_config dom0 "${@:-bash -s}"
EOS
chmod +x $W/scripts/d0
