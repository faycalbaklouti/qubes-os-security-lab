set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

pkill -f scripts/L2-twoqubes.sh; pkill -f "qvm-run -p e2e-u28-b"; pkill -f "qvm-start --skip-if-running e2e-u28-b"
for q in e2e-u28-b untrusted e2e-u28-a sys-firewall; do timeout 60 qvm-kill $q 2>&1 | tail -1; done
qvm-prefs sys-firewall maxmem 1500
timeout 600 qvm-start sys-firewall; echo "[sys-firewall start exit $?]"
timeout 120 qvm-run -p sys-firewall 'echo sys-firewall back: $(cat /proc/sys/kernel/random/boot_id); curl -sS -m 20 -o /dev/null -w "https %{http_code}\n" https://www.qubes-os.org' < /dev/null
xl list | tail -n +2 | awk '{print $1, $3}'; xl info | grep free_memory

