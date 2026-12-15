bash /root/adv20/run/poc-partb-updatevm.sh > /root/adv20/logs/other-findings/part-b-updatevm.txt 2>&1
grep -v -E '^(boot_id|[0-9a-f]{64}|qubes-core)' /root/adv20/logs/other-findings/part-b-updatevm.txt | cut -c1-200
echo "===== three-arm sequence"
bash /root/adv20/run/three-arm-sequence.sh 2>&1 | tee /root/adv20/logs/three-arm-sequence/summary.txt
for f in 1-official 2-fixed 3-official-again; do echo "--- $f uuid target"; grep -E 'ran-in|refused|Error|exit code|executed|allowed|denied' /root/adv20/logs/three-arm-sequence/$f-uuid-target.txt | cut -c1-170; done
rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0; rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0; echo "rpm -V exit $?"