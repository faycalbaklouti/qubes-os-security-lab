#!/bin/bash
cd /root/test
D=tools/run.sh; FW=firewall
SP=/usr/local/lib/python3.14/site-packages
qvm-check --quiet --running $FW || timeout 300 qvm-start $FW
timeout 60 qvm-run -p -u root $FW "mkdir -p $SP" < /dev/null
timeout 60 qvm-run -p -u root $FW "cat > $SP/sitecustomize.py" < tools/sitecustomize.py
for mode in once always; do
  qvm-check --quiet --running $FW || timeout 300 qvm-start $FW
  timeout 60 qvm-run -p -u root $FW "echo $mode > /rw/config/fail-flag; sync; cat /rw/config/fail-flag; sha256sum $SP/sitecustomize.py" < /dev/null > runs/injector-$mode.txt 2>&1
  bash $D case_early A5-fail-$mode-d0 $FW 0
done
qvm-check --quiet --running $FW || timeout 300 qvm-start $FW
timeout 60 qvm-run -p -u root $FW "rm -f /rw/config/fail-flag $SP/sitecustomize.py; sync; ls -la $SP /rw/config/fail-flag 2>&1; systemctl restart qubes-firewall; systemctl is-active qubes-firewall qubes-network" < /dev/null > runs/injector-removed.txt 2>&1
echo BATCH1B-DONE
