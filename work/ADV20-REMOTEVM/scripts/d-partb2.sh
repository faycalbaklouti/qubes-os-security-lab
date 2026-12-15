mkdir -p /root/adv20/logs/other-findings
rpm -q qubes-core-qrexec
bash /root/adv20/run/poc-partb.sh > /root/adv20/logs/other-findings/part-b-impact.txt 2>&1
sed -n '/== qubes.NotifyUpdates/,$p' /root/adv20/logs/other-findings/part-b-impact.txt | cut -c1-200