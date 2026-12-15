#!/bin/bash
# (Re)start sys-whonix on its current template snapshot, wait for real Tor and for the automatic firewall restart
# that follows sdwdate's first success, start anon-whonix, and install the test kit. Run as root in dom0.
set -u
cd /root/completion-20261212/EXP-U15-ver
qvm-check -q --running anon-whonix && qvm-shutdown --wait anon-whonix < /dev/null
qvm-check -q --running sys-whonix && qvm-shutdown --wait sys-whonix < /dev/null
qvm-start sys-whonix < /dev/null; echo "sys-whonix start: exit $?"
qvm-run --no-gui -p -u root sys-whonix 'mkdir -p /run/u15/out && chmod 755 /run/u15 && chmod 1777 /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*.sh /run/u15/*.py' < kit01.tar
for i in $(seq 1 100); do
  s=$(qvm-run --no-gui -p -u root sys-whonix 'python3 /run/u15/torstat.py 2>/dev/null | head -2 | tr "\n" " "; ls /run/sdwdate/first_success 2>/dev/null; journalctl -u whonix-firewall --no-pager -q | grep -c "OK: Whonix firewall loaded"' < /dev/null 2>/dev/null | tr '\n' ' ')
  case "$s" in *PROGRESS=100*circuit-established=1*first_success*) n=${s##* }; n=$(echo $s | awk '{print $NF}'); [ "$n" -ge 2 ] && break;; esac
  sleep 6
done
echo "gateway state after $((i*6)) s: $s"
qvm-start anon-whonix < /dev/null; echo "anon-whonix start: exit $?"
qvm-run --no-gui -p -u root anon-whonix 'mkdir -p /run/u15/out && chmod 755 /run/u15 && chmod 1777 /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*.sh /run/u15/*.py' < kit01.tar
for i in $(seq 1 40); do qvm-run --no-gui -p -u root anon-whonix 'test -e /run/sdwdate/first_success' < /dev/null 2>/dev/null && break; sleep 5; done
echo "anon-whonix time sync after $((i*5)) s: $(qvm-run --no-gui -p -u root anon-whonix 'ls /run/sdwdate/first_success 2>&1; systemctl is-active whonix-firewall' < /dev/null 2>&1 | tr '\n' ' ')"
for vm in sys-firewall sys-net; do qvm-run --no-gui -p -u root $vm 'mkdir -p /run/u15/out && tar -x -C /run/u15 && chmod 755 /run/u15/*.sh' < kit01.tar; done
qvm-run --no-gui -p -u root sys-whonix 'dpkg-query -W -f="\${Package} \${Version}\n" whonix-firewall helper-scripts qubes-whonix tor security-misc-shared uwt; sha256sum /usr/libexec/whonix-firewall/enable-firewall' < /dev/null
qvm-ls --raw-data --fields NAME,STATE --running | tr '\n' ' '; echo; xl info | grep free_memory
