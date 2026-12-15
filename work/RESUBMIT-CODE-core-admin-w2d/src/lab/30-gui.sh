#!/bin/bash
# The Qubes Backup wizard on the private lab's display.
# usage: 30-gui.sh <setup|wizard ARM|close ARM|unsetup>
X="env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
BK=/var/tmp/bk8867
ts() { date -u +%FT%TZ; }
case "$1" in
setup)
    # Lab only: log the dom0 user into XFCE on the display, so the wizard
    # runs in a real session. The lab is deleted after the run.
    echo "$(ts) setup, boot_id $(cat /proc/sys/kernel/random/boot_id)"
    getent group autologin > /dev/null || groupadd -r autologin
    gpasswd -a user autologin > /dev/null
    mkdir -p /etc/lightdm/lightdm.conf.d
    printf '[Seat:*]\nautologin-user=user\nautologin-user-timeout=0\nautologin-session=xfce\n' > /etc/lightdm/lightdm.conf.d/99-bk8867-autologin.conf
    systemctl restart lightdm
    for _ in $(seq 1 60); do
        loginctl list-sessions --no-legend | grep -q ' user .*seat0' && break
        sleep 3
    done
    loginctl list-sessions --no-legend
    sleep 25
    runuser -u user -- $X xset s off -dpms
    pkill -u user -f xfce4-screensaver
    echo "$(ts) setup done"
    ;;
wizard)
    # Qubes Backup with a saved profile (dom0 selected, a dom0 directory as
    # the destination), then Next twice: the summary page asks qubesd for
    # the backup summary.
    echo "$(ts) wizard, arm $2, $(rpm -q qubes-core-dom0) $(rpm -q qubes-manager)"
    install -d -o user -m 755 $BK
    runuser -u user -- python3 -c 'import yaml; yaml.safe_dump({"include": ["dom0"], "destination_vm": "dom0", "destination_path": "/var/tmp/bk8867", "passphrase_text": "qubes8867", "compression": True}, open("/etc/qubes/backup/qubes-manager-backup.conf", "w"))'
    runuser -u user -- $X xset s off -dpms
    pkill -u user -f xfce4-screensaver
    runuser -u user -- $X setsid qubes-backup > /var/tmp/bk8867-qubes-backup-$2.log 2>&1 < /dev/null &
    W=$($X timeout 120 xdotool search --sync --onlyvisible --name 'Qubes Backup' | head -1)
    echo "$(ts) window $W: $($X xdotool getwindowname $W)"
    sleep 8
    $X xdotool windowactivate --sync $W
    sleep 2
    echo "$(ts) key alt+n (page 1 to 2)"
    $X xdotool key --clearmodifiers alt+n
    sleep 6
    echo "$(ts) key alt+n (page 2 to the summary)"
    $X xdotool key --clearmodifiers alt+n
    sleep 20
    echo "$(ts) ready for the screenshot"
    ;;
close)
    pkill -u user -f qubes-backup
    sleep 2
    rm -f /etc/qubes/backup/qubes-manager-backup.conf /etc/qubes/backup/qubes-manager-backup-tmp.conf
    echo "--- wizard output:"
    tail -20 /var/tmp/bk8867-qubes-backup-$2.log 2> /dev/null
    rm -f /var/tmp/bk8867-qubes-backup-$2.log
    ;;
unsetup)
    rm -f /etc/lightdm/lightdm.conf.d/99-bk8867-autologin.conf
    gpasswd -d user autologin > /dev/null
    echo "unsetup done"
    ;;
*)
    echo "usage: 30-gui.sh <setup|wizard ARM|close ARM|unsetup>"
    exit 2
    ;;
esac
