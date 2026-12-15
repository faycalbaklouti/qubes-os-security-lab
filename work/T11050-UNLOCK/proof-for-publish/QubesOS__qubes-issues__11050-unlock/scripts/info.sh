#!/bin/bash
U=/root/t11050-u
echo "== host"; hostname; cat /proc/sys/kernel/random/boot_id; date -u
echo "== rpm"; rpm -q xss-lock xfce4-screensaver xfce4-session lightdm lightdm-gtk light-locker xscreensaver xdg-utils xfce4-settings-qubes xfce4-power-manager xfce4-panel 2>&1
echo "== qubes release"; cat /etc/qubes-release 2>/dev/null; uname -r
echo "== LockCommand"; $U xfconf-query -c xfce4-session -p /general/LockCommand 2>&1; echo "rc=$?"
echo "== saver settings"; $U xfconf-query -c xfce4-screensaver -l -v 2>&1
echo "== power-manager lock"; $U xfconf-query -c xfce4-power-manager -l -v 2>&1 | grep -i -E 'lock|sleep|lid'
echo "== xset q"; $U xset q 2>&1 | sed -n '/Screen Saver/,/DPMS/p'
echo "== autostart"; grep -l -i -E 'xss-lock|screensaver|light-locker' /etc/xdg/autostart/*.desktop
for f in $(grep -l -i xss-lock /etc/xdg/autostart/*.desktop); do echo "--- $f ($(rpm -qf $f))"; cat $f; done
echo "== procs"; pgrep -a -u user -f 'xfce4-screensaver|xss-lock|light-locker|xscreensaver|xfce4-power-manager' | cut -c1-200
echo "== inhibitors"; systemd-inhibit --list --no-pager
echo "== xflock4 log"; cat /tmp/t11050-xflock4.log
echo "== marks"; cat /root/t11050/logs/marks.log
echo "== saver debug (size, tail)"; ls -la /tmp/t11050-saver-debug.log 2>&1; tail -15 /tmp/t11050-saver-debug.log 2>&1
echo "== session dbus"; grep -v -E 'member=(GetActive|GetInhibitors)|^   |^\s*$' /tmp/t11050-dbus-session.log | grep -v NameAcquired | tail -30
echo "== system dbus"; grep -E 'member=(Lock|Unlock|PrepareForSleep|LockSession|UnlockSession|SetLockedHint|SwitchToGreeter|SessionNew|SessionRemoved)' /root/t11050/logs/dbus-system.log | tail -30
