#!/bin/bash
cd /root/e2e/EXP-11352-ORDER
D=tools/run.sh
bash $D observer_start
bash $D stop_and_restart B1-plain plain
for d in 0 0.5 1 2 3 4 5 6 8 10; do bash $D case_early A1-fw-d$d e2e-11352o-fw $d; done
qvm-check --quiet --running e2e-11352o-fw || timeout 300 qvm-start e2e-11352o-fw
timeout 60 qvm-run -p -u root e2e-11352o-fw "chmod 755 /rw/config/qubes-firewall.d/50-e2e-slow-start; ls -la /rw/config/qubes-firewall.d" < /dev/null
for d in 0 2 4 6 8; do bash $D case_early A2-fwslow-d$d e2e-11352o-fw $d; done
timeout 60 qvm-run -p -u root e2e-11352o-fw "chmod 644 /rw/config/qubes-firewall.d/50-e2e-slow-start; ls -la /rw/config/qubes-firewall.d" < /dev/null
for d in 0 1 2 4 6; do bash $D case_early A3-dfw-d$d e2e-11352o-dfw $d; done
qvm-check --quiet --running e2e-11352o-c1 && timeout 120 qvm-shutdown --wait e2e-11352o-c1
qvm-prefs e2e-11352o-c1 netvm e2e-11352o-fw
for d in 0 1 2 3 5; do bash $D case_start_during_shutdown A4-d$d $d; done
echo BATCH1-DONE
