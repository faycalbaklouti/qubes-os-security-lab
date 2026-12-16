#!/bin/bash
## End-to-end run for Whonix/qubes-whonix#11 in dom0 of a Qubes OS 4.3.2 lab.
## Usage: run.sh <arm> <deb> [regression]
## Installs <deb> in a clone of whonix-workstation-18, prepares the home
## directory of a throwaway AppVM based on it, boots the AppVM so that
## qubes-whonix-postinit.service runs replace-ips, and prints the result.
set -u
arm="$1"; deb="$2"; mode="${3:-attack}"
tpl=rv3qw11-wst; vm=rv3qw11-ws
say() { printf '$ %s\n' "$*"; }
in_vm() {  ## in_vm <qube> <user> <command>
  printf '[%s:%s]$ %s\n' "$1" "$2" "$3"
  qvm-run -q -p -u "$2" "$1" "$3" 2>&1; echo "[rc=$?]"
}

echo "=== arm: $arm ($mode) $(date -u +%FT%TZ) ==="
cat /etc/qubes-release; rpm -q xen qubes-core-dom0
say sha256sum "$(basename "$deb")"; sha256sum "$deb" | cut -c1-64

if [ "${INSTALLED:-}" = 1 ]; then
  echo "(same .deb as the one already installed in the template: no reinstall)"
else
  qvm-start -q "$tpl"
  qvm-run -q -p -u root "$tpl" 'cat > /tmp/qubes-whonix.deb' < "$deb"
  in_vm "$tpl" root 'dpkg -i /tmp/qubes-whonix.deb >/dev/null 2>&1 && dpkg-query -W qubes-whonix && sha256sum /usr/lib/qubes-whonix/replace-ips && . /etc/os-release && echo "$PRETTY_NAME"'
  qvm-shutdown -q --wait "$tpl"
fi

qvm-start -q "$vm"
in_vm "$vm" root 'dpkg-query -W qubes-whonix; sha256sum /usr/lib/qubes-whonix/replace-ips'
if [ "$mode" = attack ]; then
  in_vm "$vm" root 'printf "root-secret-header\ndefault_ws = 10.152.152.11\n" > /rw/rv3-victim.conf && chmod 600 /rw/rv3-victim.conf && sha256sum /rw/rv3-victim.conf'
  in_vm "$vm" user 'rm -rf ~/.xchat2 ~/.config/hexchat; mkdir -p ~/.xchat2 ~/.config/hexchat && ln -s /rw/rv3-victim.conf ~/.xchat2/xchat.conf && mkfifo ~/.config/hexchat/hexchat.conf && ls -l ~/.xchat2/xchat.conf ~/.config/hexchat/hexchat.conf'
else
  in_vm "$vm" user 'rm -rf ~/.xchat2 ~/.config/hexchat; mkdir -p ~/.xchat2 && printf "network_server = 10.152.152.10\ndcc_ip = 10.152.152.11\n" > ~/.xchat2/xchat.conf && cat ~/.xchat2/xchat.conf'
fi
qvm-shutdown -q --wait "$vm"

say qvm-start "$vm"
qvm-start -q "$vm"
in_vm "$vm" root 'timeout 240 systemctl is-system-running --wait; echo "wait rc=$?"; uptime'
in_vm "$vm" root 'qubesdb-read /qubes-ip; qubesdb-read /qubes-gateway; systemctl show -p ActiveState,SubState qubes-whonix-postinit; ps -eo pid,etime,cmd | grep "[r]eplace-ips" || echo "no replace-ips process"; journalctl -b -u qubes-whonix-postinit -o cat --no-pager | grep -E "replace-ips INFO|ERROR|filelist updated"'
if [ "$mode" = attack ]; then
  in_vm "$vm" root 'sha256sum /rw/rv3-victim.conf; cat /rw/rv3-victim.conf'
  in_vm "$vm" root 'pkill -9 -f /usr/lib/qubes-whonix/replace-ips; rm -f /rw/rv3-victim.conf /home/user/.xchat2/xchat.conf /home/user/.config/hexchat/hexchat.conf; true'
else
  in_vm "$vm" root 'ls -l /home/user/.xchat2/xchat.conf; cat /home/user/.xchat2/xchat.conf; grep ^nameserver /etc/resolv.conf'
fi
qvm-shutdown -q --wait "$vm"
echo "=== end $arm ==="
