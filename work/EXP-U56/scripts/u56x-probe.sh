#!/bin/sh
set -u
L=u56x
sh /srv/e2e/u56x/boot-u56x.sh || { echo PROBE-ABORTED; exit 3; }
sh /srv/e2e/u56x/u56x-ssh-setup.sh | tail -6
F=/srv/e2e/$L/vm/mux/ssh_config
scp -q -F $F /srv/e2e/u56x/probe-pv-ldt-return.tgz /srv/e2e/u56x/xtf-run.py dom0:/root/
ssh -F $F dom0 'mkdir -p /root/e2e-exp-u56-xtf && cd /root/e2e-exp-u56-xtf && mv /root/probe-pv-ldt-return.tgz /root/xtf-run.py . && tar xzf probe-pv-ldt-return.tgz && xl dmesg | grep -i -E "FRED|IDT" | head -5; timeout 300 python3 xtf-run.py /root/e2e-exp-u56-xtf/root/xtf functional /root/e2e-exp-u56-xtf/out-probe pvh'
scp -q -F $F dom0:/root/e2e-exp-u56-xtf/out-probe/results.json /srv/e2e/u56x/probe-results-4.22.0.json
sh /srv/e2e/u56x/u56x-stop.sh | tail -3
echo PROBE-SCRIPT-END
