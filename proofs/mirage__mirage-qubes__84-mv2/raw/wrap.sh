#!/bin/bash
cd /root/e2e/MV2/mq; . ../common.sh
sed -i "s/NEWSHA/$(cat new.sha)/" run_mq84.sh
install_kernel e2e-mv2-mq-base mq84-peer-base.xen; install_kernel e2e-mv2-mq-new mq-peer-new.xen
install_kernel e2e-mv2-mqfw-base mq84-fw-base.xen; install_kernel e2e-mv2-mqfw-new mq-fw-new.xen
./run_mq84.sh > run-all.log 2>&1; echo "rc=$?" >> run-all.log
rm -rf /var/lib/qubes/vm-kernels/e2e-mv2-mq-* /var/lib/qubes/vm-kernels/e2e-mv2-mqfw-*
echo MQ-RUN-DONE >> run-all.log
