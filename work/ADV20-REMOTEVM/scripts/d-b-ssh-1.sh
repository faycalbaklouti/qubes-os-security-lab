qvm-check -q a20-work 2>/dev/null || qvm-create --class RemoteVM --label red --property relayvm=air-relay --property transport_rpc=qubesair.SSHProxy a20-work
qvm-start --skip-if-running air-drop
bash /root/adv20/run/setup-b-ssh-1.sh 2>&1