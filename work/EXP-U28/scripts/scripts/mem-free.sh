set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

pkill -f "qvm-start --skip-if-running e2e-u28-nosudo"; pkill -f "qvm-run -p e2e-u28-bk"; sleep 2
qvm-kill e2e-u28-bk 2>/dev/null
qvm-shutdown --wait --timeout 120 e2e-u28-nosudo sys-usb 2>&1 | tail -3
for q in mytcp-service mytcp-service-bis untrusted e2e-u28-work2 e2e-u28-bk e2e-u28-nosudo e2e-u28-stock e2e-u28-tpl; do qvm-check -q $q 2>/dev/null && qvm-prefs $q maxmem 1200; done
sleep 15
xl list | tail -n +2 | awk '{print $1, $3}'
xl info | grep free_memory

