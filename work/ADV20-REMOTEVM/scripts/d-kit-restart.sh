pkill -f kit-three-arms.sh; sleep 1
cat /root/adv20/logs/kit/progress 2>/dev/null | tail -n 5
rpm -q qubes-core-qrexec
bash /root/adv20/run/swap-rpm.sh official > /dev/null 2>&1; rpm -q qubes-core-qrexec; rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0; echo "rpm -V rc=$?"
bash /root/adv20/run/repro-cleanup.sh 2>&1 | tail -n 3
rm -rf /root/adv20/logs/kit
chmod +x /root/adv20/run/*.sh
( setsid nohup /root/adv20/run/kit-three-arms.sh > /dev/null 2>&1 < /dev/null & )
echo "kit restarted"; xl info | grep free_memory