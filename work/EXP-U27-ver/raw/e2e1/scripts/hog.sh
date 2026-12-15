#!/bin/bash
timeout 110 /srv/e2e/lab-u27v/d0 'date -u +%T; cat /proc/sys/kernel/random/boot_id; xl list | cut -c1-80; for q in e2e-u27v-up e2e-u27v-fw e2e-u27v-c1; do echo "== $q"; timeout 30 qvm-run -p -u root $q "uptime; top -b -n 1 -o %CPU | sed -n 7,13p | cut -c1-110; rpm -q python3-nftables 2>&1 | head -n 1" < /dev/null; done' < /dev/null; echo "rc=$?"
