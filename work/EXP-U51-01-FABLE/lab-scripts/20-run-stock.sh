#!/bin/bash
cd /root/gui-permissions-test
bash /root/gui-permissions-test/gui-permissions-test.sh all > /root/gui-permissions-test/run-stock-4.3.19.log 2>&1
echo "test script rc=$?"
tail -n 20 /root/gui-permissions-test/run-stock-4.3.19.log
