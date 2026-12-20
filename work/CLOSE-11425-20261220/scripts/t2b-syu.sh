#!/bin/bash
set -u
C=e2e-c11425-tpl
R() { timeout 900 qvm-run -p -u root "$C" "$1"; }
hdr() { echo; echo "######## $1 ($(date -u +%FT%TZ))"; }
echo "== CLOSE-11425-20261220 t2 (second run) on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-check $C >/dev/null 2>&1 || { timeout 900 qvm-clone archlinux $C; qvm-prefs $C label black; }; qvm-check --running $C >/dev/null 2>&1 || timeout 300 qvm-start $C
R 'ls -la /var/lib/pacman/sync/; mkdir -p /srv/mirror/repo && tar -xzf - -C /srv/mirror/repo && sha256sum /srv/mirror/repo/*' < /root/e2e/c11425-repo-dbs.tar.gz
R 'cp -a /etc/pacman.d/mirrorlist /root/mirrorlist.stock; cp -a /etc/pacman.d/90-qubes-current.conf /root/90-qubes-current.conf.stock
echo "Server = file:///srv/mirror/repo" > /etc/pacman.d/mirrorlist
sed -i "s|^Server = .*|Server = file:///srv/mirror/repo|" /etc/pacman.d/90-qubes-current.conf
echo "pacman servers now: $(grep -h ^Server /etc/pacman.d/mirrorlist /etc/pacman.d/90-qubes-current.conf | tr "\n" " ")"'
hdr "versions before"
R 'pacman -Q xorg-server xorg-server-common xf86-input-libinput qubes-vm-gui'
hdr "pacman -Syu --noconfirm against the 20 Dec 20:30 UTC repositories (Arch core/extra/multilib, qubes-r4.3-current)"
R 'pacman -Syu --noconfirm; echo "pacman rc=$?"'
hdr "versions after"
R 'pacman -Q xorg-server xorg-server-common xf86-input-libinput qubes-vm-gui'
R 'cp -a /root/mirrorlist.stock /etc/pacman.d/mirrorlist; cp -a /root/90-qubes-current.conf.stock /etc/pacman.d/90-qubes-current.conf; rm -rf /srv/mirror; echo "servers restored: $(grep -h ^Server /etc/pacman.d/90-qubes-current.conf)"'
hdr "normal use: Xorg, gui agent and a terminal window"
R 'XL=$(ls /var/log/Xorg.0.log /home/user/.local/share/xorg/Xorg.0.log 2>/dev/null | head -1); echo "Xorg log: $XL"; grep -E "X.Org X Server [0-9]|Loading /usr/lib/xorg/modules/drivers/(dummyqbs|qubes)_drv|\\(EE\\)|no screens found" $XL | head; echo "qubes-gui-agent: $(systemctl is-active qubes-gui-agent)"'
sp=$(pgrep -u user -x xfce4-session | head -1)
eval "$(tr '\0' '\n' < /proc/"$sp"/environ | grep -E '^(DISPLAY|XAUTHORITY)=' | sed 's/^/export /')"
( timeout 120 qvm-run -q -u user $C 'xfce4-terminal --title=c11425-check -x sleep 300' >/dev/null 2>&1 & )
W=""; for i in $(seq 1 60); do W=$(su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool search --onlyvisible --class '^$C:'" 2>/dev/null | head -1); [ -n "$W" ] && break; sleep 1; done
if [ -n "$W" ]; then echo "dom0 sees window $W: '$(su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool getwindowname $W")' $(su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xdotool getwindowgeometry $W" | tr '\n' ' ')"; else echo "dom0 window: NOT FOUND"; fi
rm -f /tmp/c11425.png; su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 20 xfce4-screenshooter -f -s /tmp/c11425.png" >/dev/null 2>&1; mv /tmp/c11425.png /root/e2e/c11425-screen.png 2>/dev/null && echo "screenshot: $(stat -c %s /root/e2e/c11425-screen.png) bytes"; echo "screensaver: $(su user -s /bin/bash -c "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY timeout 5 xfce4-screensaver-command -q" 2>&1 | head -1)"
R 'echo "terminal process in qube: $(pgrep -a xfce4-terminal | head -1)"'
hdr "cleanup"
timeout 300 qvm-shutdown --wait $C; echo "shutdown rc=$?"
timeout 300 qvm-remove -f $C; echo "remove rc=$?"
qvm-check $C 2>&1
rm -f /root/e2e/c11425-repo-dbs.tar.gz /root/e2e/c11425-t1.sh /root/e2e/c11425-t2.sh
echo "$(date -u +%FT%TZ) CLOSE-11425-20261220 END: throwaway $C removed, no dom0 package change, archlinux template untouched (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
echo "== done $(date -u +%FT%TZ)"
