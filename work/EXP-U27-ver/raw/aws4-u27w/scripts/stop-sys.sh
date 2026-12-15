#!/bin/bash
timeout 200 /srv/e2e/u27w/d0 'for q in sys-whonix sys-firewall sys-usb sys-net; do qvm-prefs $q autostart False; qvm-check --running $q > /dev/null 2>&1 && { timeout 40 qvm-kill $q; echo "killed $q rc=$?"; }; done; systemctl list-jobs --no-pager | head -5; xl list | cut -c1-70; xl info | grep free_memory' < /dev/null; echo "rc=$?"
