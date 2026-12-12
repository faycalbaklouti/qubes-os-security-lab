#!/bin/bash
cd /root/e2e/MV2/dh; . ../common.sh
sed -i "s/NEWSHA/$(cat new.sha)/" run_dnshole.sh
(cd bl && tar cf ../tracking.tar tracking.txt)
install_kernel e2e-mv2-dns-base dh-base.xen; install_kernel e2e-mv2-dns-new dh-new.xen
./run_dnshole.sh > run-all.log 2>&1; echo "rc=$?" >> run-all.log
rm -rf /var/lib/qubes/vm-kernels/e2e-mv2-dns-base /var/lib/qubes/vm-kernels/e2e-mv2-dns-new
echo DH-RUN-DONE >> run-all.log
