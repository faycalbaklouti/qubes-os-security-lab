mkdir -p /root/completion-20261212/l1b
cp /tmp/l1b-live-new.sh /root/completion-20261212/l1b/live.sh
cd /root/completion-20261212/l1b && setsid nohup bash ./live.sh </dev/null > live.log 2>&1 &
sleep 2; echo launched; cat /root/completion-20261212/l1b/live.log | head -3
