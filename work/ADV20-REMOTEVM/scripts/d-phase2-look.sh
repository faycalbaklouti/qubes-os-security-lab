cd /root/adv20/logs
cat phase2.progress
echo "===== part-b-impact.txt"; cat arm1-stock/part-b-impact.txt | cut -c1-220
echo "===== arm1b install.txt"; cat arm1b-stock-rebuild/install.txt | cut -c1-200
echo "===== arm1b regression-test.txt"; cat arm1b-stock-rebuild/regression-test.txt 2>&1 | cut -c1-200
echo "===== arm2 install.txt"; cat arm2-fixed/install.txt 2>&1 | cut -c1-200
ls -la arm2-fixed/ arm1-stock/