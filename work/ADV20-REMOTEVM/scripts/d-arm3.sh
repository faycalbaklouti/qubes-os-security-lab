L=/root/adv20/logs; mkdir -p $L/arm3-reverted $L/other-findings
bash /root/adv20/run/swap-rpm.sh official > $L/arm3-reverted/install.txt 2>&1
cat $L/arm3-reverted/install.txt | grep -E 'before|after|rpm exit|rpm -V|parser.py|service=|policy daemon'
bash /root/adv20/run/run-arm.sh arm3-reverted kit-only
bash /root/adv20/run/poc-h0201-noninteractive.sh > $L/arm3-reverted/remotevm-cases.txt 2>&1
grep -E '^###|ran-in|refused|executed' $L/arm3-reverted/remotevm-cases.txt | cut -c1-140
