#!/bin/bash
cd /root/test
D=tools/run.sh
bash $D observer_start
bash $D stop_and_restart B1-plain plain
for d in 0 0.5 1 2 3 4 5 6 8 10; do bash $D case_early A1-fw-d$d firewall $d; done
qvm-check --quiet --running firewall || timeout 300 qvm-start firewall
timeout 60 qvm-run -p -u root firewall "chmod 755 /rw/config/qubes-firewall.d/50-slow-start; ls -la /rw/config/qubes-firewall.d" < /dev/null
for d in 0 2 4 6 8; do bash $D case_early A2-fwslow-d$d firewall $d; done
timeout 60 qvm-run -p -u root firewall "chmod 644 /rw/config/qubes-firewall.d/50-slow-start; ls -la /rw/config/qubes-firewall.d" < /dev/null
for d in 0 1 2 4 6; do bash $D case_early A3-dfw-d$d disp-firewall $d; done
qvm-check --quiet --running client && timeout 120 qvm-shutdown --wait client
qvm-prefs client netvm firewall
for d in 0 1 2 3 5; do bash $D case_start_during_shutdown A4-d$d $d; done
echo BATCH1-DONE
