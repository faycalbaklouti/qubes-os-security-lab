#!/bin/bash
# QubesOS/qubes-issues#11050 unlock test: gather the proof files from the lab run into one folder (run on the KVM host after the batches)
set -u
RUN=/srv/e2e/t11050/run
OUT=/srv/e2e/t11050/proof
D0="timeout 120 ssh -F /srv/e2e/t11050/vm/ssh_config t11050-dom0"
rm -rf "$OUT"
mkdir -p "$OUT/logs" "$OUT/screens" "$OUT/scripts"

cp "$RUN/results.jsonl" "$RUN/input-events.jsonl" "$OUT/logs/"
cp "$RUN/batch.log" "$OUT/logs/driver.log"
cp "$RUN/drive.py" "$RUN/drive.py.batch1" "$RUN/batch.sh" "$RUN/batch2.sh" "$RUN/skip-runs.txt" "$RUN/menu-items.json" \
   "$RUN/dom0/h" "$RUN/dom0/info.sh" "$RUN/dom0/xflock4-wrapper" /srv/e2e/t11050/boot-lab-t11050.sh "$OUT/scripts/"
cp "$RUN/collect.sh" "$OUT/scripts/"

$D0 "cat /tmp/t11050-xflock4.log" > "$OUT/logs/xflock4-trace.log"
$D0 "cat /tmp/t11050-dbus-session.log" > "$OUT/logs/dbus-session-screensaver.log"
$D0 "grep -E 'member=(Lock|Unlock|PrepareForSleep|LockSession|UnlockSession|SetLockedHint|SwitchToGreeter|ActivateSession)' /root/t11050/logs/dbus-system.log" \
   > "$OUT/logs/dbus-system-lock-events.log"
$D0 "journalctl -b --no-pager -o short-precise --since '2026-12-15 11:40' -t lightdm -t xfce4-screensaver -t xss-lock \
     -t systemd-logind -t qubesd -t 52qubes-pause-vms -t systemd-sleep -t kernel" \
   | grep -v -E 'of user root|Removed session|logged out|audit|vif|blkback' > "$OUT/logs/journal-lock-suspend.log"
grep -a -E 'ACPI S3|PM: suspend (entry|exit)|Waking up from system sleep' /srv/e2e/t11050/vm/com1-boot.log \
   > "$OUT/logs/serial-console-s3.log"
$D0 "hostname; cat /proc/sys/kernel/random/boot_id; cat /etc/qubes-release; uname -r; xl info | grep -E 'xen_(major|minor|extra)'; \
     rpm -q xen-hypervisor xss-lock xfce4-screensaver xfce4-session lightdm lightdm-gtk light-locker xscreensaver xdg-utils \
     xfce4-settings-qubes xfce4-power-manager xfce4-panel; /root/t11050-u xfconf-query -c xfce4-session -p /general/LockCommand; \
     /root/t11050-u xfconf-query -c xfce4-screensaver -l -v; /root/t11050-u xset q | sed -n '/DPMS/,\$p'; \
     systemd-inhibit --list --no-pager; grep -H . /etc/xdg/autostart/xfce4-xss-lock.desktop" > "$OUT/logs/versions-and-settings.txt" 2>&1

cp "$RUN"/shots/*.png "$OUT/screens/"
ls -la "$OUT" "$OUT/logs" "$OUT/screens" "$OUT/scripts"
du -sh "$OUT"
