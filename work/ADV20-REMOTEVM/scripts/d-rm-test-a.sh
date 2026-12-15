echo "--- update check"; cat /root/adv20/update-check.log | tail -n 30
echo "--- remove a RemoteVM"
qvm-remove -f air-drop; echo "rc=$?"
qvm-ls --raw-data --fields NAME,CLASS | grep -E 'air-|a20-'
xl info | grep free_memory
