mkdir -p /root/adv20/logs
logger -t adv20 "ADV20 CASE A4-ask-try1 BEGIN"
qvm-run -q -u root --no-gui a20-relay "logger -t adv20 'ADV20 CASE A4-ask-try1 BEGIN'" < /dev/null
( setsid nohup bash -c 'qvm-run -q -p --no-gui a20-work "qrexec-client-vm a20-vault-remote test.Where+ask; echo exit code \$?" < /dev/null > /root/adv20/logs/a4-ask-try1.out 2>&1' > /dev/null 2>&1 < /dev/null & )
sleep 5; echo started; date -u +%T
