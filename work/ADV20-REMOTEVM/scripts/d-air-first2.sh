. /root/adv20/run/poc-lib.sh
qvm-run -q -p --no-gui a20-relay 'timeout 60 ssh air-vault hostname; echo "ssh exit code $?"' < /dev/null 2>&1
run_case AIR1-control-direct a20-work "qrexec-client-vm air-vault test.Where+airdirect"
