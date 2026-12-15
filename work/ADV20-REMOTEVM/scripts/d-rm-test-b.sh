tail -n 4 /root/adv20/setup-b.log
qvm-remove -f a20-work; echo "rc=$?"
qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E 'air-|a20-|^work|^vault'
