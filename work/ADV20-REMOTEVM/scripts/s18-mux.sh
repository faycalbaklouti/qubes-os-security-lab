set -u
cd /srv/e2e/scripts
for f in mux/master.sh mux/proxy.sh mux/serial-proxy.py dom0-exec.py dom0-exec-locked.sh dom0-ssh-proxy.sh qmp.py unlock-lab.sh; do echo "######## $f"; cat $f; echo; done
echo "######## lab1 mux dir"; ls -la /srv/e2e/lab1/vm/mux/ ; echo "--- ssh_config"; cat /srv/e2e/lab1/vm/mux/ssh_config 2>/dev/null
echo "######## u23 lab (another lane's private lab) layout"; ls -la /srv/e2e/u23/ /srv/e2e/u23/vm 2>/dev/null | head -30
