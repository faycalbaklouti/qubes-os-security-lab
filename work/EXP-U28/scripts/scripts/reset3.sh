set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

for s in L4-guifw L3-portfwd L8-misc; do pkill -f scripts/$s.sh; done; sleep 1
pkill -f "qvm-run -p e2e-u28-fw"; pkill -f "qvm-run -p e2e-u28-dest"; pkill -f "qvm-start --skip-if-running e2e-u28-a"
timeout 120 qvm-run -p -u root sys-net 'pkill -f "tcpdump -n -l -i eth0"; ip netns del lan 2>/dev/null; ip link del ens6 2>/dev/null; echo sys-net-clean' < /dev/null
for q in e2e-u28-dest e2e-u28-a e2e-u28-fw; do timeout 90 qvm-kill $q 2>&1 | tail -1; done
xl list | tail -n +2 | awk '{print $1, $3}'; xl info | grep free_memory

