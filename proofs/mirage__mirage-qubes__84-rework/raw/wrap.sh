#!/bin/bash
cd /root/e2e/RV3MQ84; . ./common.sh
echo "start $(date -u +%FT%TZ) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
install_kernel e2e-rv3mq-mq-base mq84-peer-base.xen; install_kernel e2e-rv3mq-mq-new mq-peer-new.xen
install_kernel e2e-rv3mq-mqfw-base mq84-fw-base.xen; install_kernel e2e-rv3mq-mqfw-new mq-fw-new.xen
./run_mq84.sh > run-all.log 2>&1; echo "run_mq84 rc=$?"
./run_rexec.sh > run-rexec.log 2>&1; echo "run_rexec rc=$?"
rm -rf /var/lib/qubes/vm-kernels/e2e-rv3mq-*
echo "left qubes: $(qvm-ls --raw-list | grep -c e2e-rv3mq)"
echo "RV3MQ-RUN-DONE $(date -u +%FT%TZ)"
