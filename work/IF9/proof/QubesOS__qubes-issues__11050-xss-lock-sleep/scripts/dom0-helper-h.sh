#!/bin/bash
# dom0 helper for lane IF9 tests (private nested lab if9)
U=/root/if9/u
case "$1" in
  at_greeter) ! pgrep -u user -x xfconfd >/dev/null && loginctl list-sessions --no-legend | awk '$6=="greeter"' | grep -q . ;;
  session_up) pgrep -u user -x xfce4-panel >/dev/null && pgrep -u user -x xfsettingsd >/dev/null && pgrep -u user -fx xfce4-screensaver >/dev/null && [ "$(cat /home/user/.config/qubes-xfce-config-update 2>/dev/null)" = "$2" ] ;;
  saver) $U xfce4-screensaver-command -q | head -1 ;;
  shortcuts) $U xfconf-query -c xfce4-keyboard-shortcuts -l -v | grep -E '^/commands/custom/' | grep -E 'Alt>l|Alt>L|Alt>Delete|LogOff|Super>m' ;;
  logout) $U xfce4-session-logout --logout --fast ;;
  fresh_profile) d=/root/if9/backup/profile-$(date +%s); mkdir -p $d; mv /home/user/.config/xfce4 /home/user/.config/qubes-xfce-config-update $d/ 2>/dev/null; echo "moved the user's Xfce profile aside to $d"; ls /home/user/.config ;;
  versions) hostname; echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; uname -r; xl info | grep -E '^xen_(version|extra)'; rpm -q qubes-release xfce4-settings-qubes libxfce4ui xfce4-settings xfce4-session xfce4-screensaver xfwm4 qubes-core-dom0 2>&1 ;;
  pkg) rpm -q xfce4-settings-qubes; grep -c 'Control&gt;&lt;Alt&gt;L' /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml | sed 's/^/<Control><Alt>L entries in the shipped shortcut list: /' ;;
  install) rpm -Uvh $3 /root/if9/rpms/$2 2>&1 | tail -2; rpm -q xfce4-settings-qubes ;;
  verify) rpm -V xfce4-settings-qubes && echo "rpm -V xfce4-settings-qubes: clean" ;;
  migration)
    P="/commands/custom/<Control><Alt>L"; C=xfce4-keyboard-shortcuts; F=/home/user/.config/qubes-xfce-config-update
    echo "case A: the user bound <Control><Alt>L to their own command"
    $U xfconf-query -c $C -p "$P" -n -t string -s xfce4-terminal; echo 3 > $F
    $U /usr/lib/qubes/update-xfce-config 2>/dev/null; echo "  update-xfce-config rc=$?, value now: $($U xfconf-query -c $C -p "$P" 2>&1), step $(cat $F)"
    echo "case B: the entry still has the shipped value"
    $U xfconf-query -c $C -p "$P" -s xfce4-session-logout; echo 3 > $F
    $U /usr/lib/qubes/update-xfce-config 2>/dev/null; echo "  update-xfce-config rc=$?, value now: $($U xfconf-query -c $C -p "$P" 2>&1), step $(cat $F)"
    echo "case C: running it again changes nothing"
    $U /usr/lib/qubes/update-xfce-config 2>/dev/null; echo "  update-xfce-config rc=$?, step $(cat $F)" ;;
  winfo) $U python3 /opt/if9/xstack.py ;;
  guidargs)
    pgrep -a qubes-guid | grep -E -- "-N $2( |$)" | head -1 | cut -c1-300
    echo "qubes-guid processes started with --screensaver-name: $(pgrep -a qubes-guid | grep -c -- '--screensaver-name')" ;;
  *) echo "unknown $1"; exit 2 ;;
esac
