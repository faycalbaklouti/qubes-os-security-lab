#!/bin/bash
X() { timeout 60 python3 /srv/e2e/scripts/dom0-exec.py /srv/e2e/u27v/vm/hvc1.sock "$1" 50; echo "[rc=$?]"; }
X "date -u +%T; xl list; systemctl is-active qubes-suspend sleep.target suspend.target systemd-suspend qubesd 2>&1 | tr '\n' ' '; systemctl list-jobs --no-pager | head -8"
X "journalctl -b --no-pager -o short-precise --since '04:37:30' -u qubes-suspend -u systemd-suspend -u systemd-logind | tail -n 25 | cut -c1-230"
X "tail -n 25 /var/log/xen/console/guest-e2e-u27v-fw.log | cut -c1-200"
X "tail -n 12 /var/log/xen/console/guest-e2e-u27v-c1.log | cut -c1-200"
