#!/bin/bash
date -u +%T
python3 /srv/e2e/scripts/qmp.py lab-u27v cmd '{"execute":"query-status"}'
timeout 40 /srv/e2e/lab-u27v/d0 'date -u +%T; systemctl list-jobs --no-pager | head -8; journalctl -b --no-pager -o short-precise --since "-3min" -u qubes-suspend -u systemd-suspend -u qubesd -t systemd-sleep -t kernel | grep -v audit | tail -n 25 | cut -c1-220; xl list' < /dev/null
echo "d0 rc=$?"
