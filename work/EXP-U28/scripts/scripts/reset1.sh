set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

pkill -f scripts/L1-connecttcp.sh; pkill -f "qvm-run -p untrusted"; pkill -f "qvm-run -p mytcp"
for q in mytcp-service mytcp-service-bis untrusted e2e-u28-nosudo e2e-u28-bk sys-usb; do timeout 60 qvm-kill $q 2>&1 | tail -1; done
for q in mytcp-service mytcp-service-bis untrusted e2e-u28-work2 e2e-u28-bk e2e-u28-nosudo e2e-u28-stock e2e-u28-tpl; do qvm-check -q $q 2>/dev/null && { qvm-prefs $q maxmem 0; qvm-prefs $q memory 800; qvm-prefs $q qrexec_timeout 600; }; done
sleep 10
xl list | tail -n +2 | awk '{print $1, $3}'; xl info | grep free_memory
qvm-ls --running -O NAME,STATE,MEMORY

