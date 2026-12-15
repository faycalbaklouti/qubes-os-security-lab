#!/bin/bash
set -u
L=/root/completion-20261212/exp-u66-ver
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }
FW=e2e-exp-u66-ver-fw; B=e2e-exp-u66-ver-b
POL=/etc/qubes/policy.d/29-e2e-exp-u66-ver.policy

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
run xl info free_memory

say "throwaway net qube (Fedora, no uplink) and an OpenBSD app qube from openbsd-8 (its host key is compared with the template's key in L2)"
run qvm-create --class AppVM --template fedora-44-xfce --label orange $FW
run qvm-prefs $FW provides_network True
run qvm-prefs $FW netvm ''
run qvm-prefs $FW memory 400
run qvm-prefs $FW maxmem 400
for v in $B; do
  run qvm-create --class AppVM --template openbsd-8 --label green $v
  run qvm-prefs $v netvm $FW
  run qvm-prefs $v memory 1024
  run qvm-prefs $v maxmem 1024
  run qvm-prefs $v qrexec_timeout 3600
done
run qvm-start $FW

cat > guest-L3-key.sh <<'G'
i=0; while [ ! -f /var/run/qubes/qubes-late.done ] && [ $i -lt 180 ]; do sleep 1; i=$((i+1)); done
echo "late.done after ${i}s; hostname $(hostname); vm type $(/usr/local/bin/qubesdb-read /qubes-vm-type)"
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
ls -la /etc/ssh/ssh_host_ed25519_key
G

say "app qube B: host key, listeners, pf, audio socket, user listener"
T0=$(date +%s); run qvm-start $B; echo "$B start took $(( $(date +%s) - T0 )) s"
echo "\$ qvm-run -p -u root $B 'sh -s' < guest-L3-key.sh"; qvm-run -p -u root $B 'sh -s' < guest-L3-key.sh 2>&1; echo "[rc=$?]"
cat > guest-L3-b.sh <<'G'
ifconfig xnf0 | grep -E "inet "
netstat -ln -f inet; netstat -ln -f inet6
pfctl -sr 2>&1
ls -la /tmp/sndio 2>&1; ps -axo user,comm | grep -E "qubes-audio|sshd" | sort -u
ls -la /etc/doas.conf 2>&1
G
echo "\$ qvm-run -p -u root $B 'sh -s' < guest-L3-b.sh"; qvm-run -p -u root $B 'sh -s' < guest-L3-b.sh 2>&1; echo "[rc=$?]"
cat > guest-L3-listener.sh <<'G'
printf 'U66VER-USER-LISTENER-OK\n' > /tmp/u66ver-msg
nohup nc -l 8001 < /tmp/u66ver-msg > /dev/null 2>&1 &
sleep 1; echo "listener started as $(id -un)"
G
echo "\$ qvm-run -p -u user $B 'sh -s' < guest-L3-listener.sh"; qvm-run -p -u user $B 'sh -s' < guest-L3-listener.sh 2>&1; echo "[rc=$?]"
BIP=$(qvm-prefs $B ip); echo "B ip=$BIP"
cat > fw-probe.py <<P
import socket
for port in (22, 8001):
    s = socket.socket(); s.settimeout(5)
    try:
        s.connect(("$BIP", port)); print("net qube -> B:%d CONNECTED, first bytes %r" % (port, s.recv(64)))
    except Exception as e:
        print("net qube -> B:%d %s" % (port, e))
    finally:
        s.close()
P
echo "\$ qvm-run -p -u root $FW 'python3 -' < fw-probe.py"; qvm-run -p -u root $FW 'python3 -' < fw-probe.py 2>&1; echo "[rc=$?]"

say "qvm-open-in-vm with a URL as root and as user (finding U66-04)"
echo "qubes.OpenURL * $B $FW allow" > $POL
run cat $POL
printf '%s\n' '#!/bin/sh' 'read -r u; printf "%s\n" "$u" >> /tmp/openurl-seen.txt' > fw-openurl.sh
echo "\$ install a recording qubes.OpenURL handler in $FW (/usr/local/etc/qubes-rpc)"
qvm-run -p -u root $FW 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/qubes.OpenURL && chmod 755 /usr/local/etc/qubes-rpc/qubes.OpenURL' < fw-openurl.sh 2>&1; echo "[rc=$?]"
run qvm-run -p -u root $B "/usr/local/bin/qvm-open-in-vm $FW https://example.com/u66ver-from-root"
run qvm-run -p -u user $B "/usr/local/bin/qvm-open-in-vm $FW https://example.com/u66ver-from-user"
run qvm-run -p -u root $FW 'cat /tmp/openurl-seen.txt'
run rm -f $POL

run qvm-shutdown --wait $B
echo "L3-DONE"
