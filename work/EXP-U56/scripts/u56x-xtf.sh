#!/bin/sh
set -eu
F=/srv/e2e/u56x/vm/mux/ssh_config
scp -q -F $F /srv/e2e/u56x/xtf-install.tgz /srv/e2e/u56x/xtf-run.py dom0:/root/
ssh -F $F dom0 'mkdir -p /root/e2e-exp-u56-xtf && cd /root/e2e-exp-u56-xtf && mv /root/xtf-install.tgz /root/xtf-run.py . && tar xzf xtf-install.tgz && sha256sum xtf-run.py xtf-install.tgz && pgrep -a xenconsoled | head -1'
ssh -F $F dom0 'cd /root/e2e-exp-u56-xtf && timeout 3000 python3 xtf-run.py /root/e2e-exp-u56-xtf/root/xtf functional,utility,special,xsa /root/e2e-exp-u56-xtf/out-4.22.0-all-pvh pvh 2>&1 | tee out-4.22.0-all-pvh.log'
