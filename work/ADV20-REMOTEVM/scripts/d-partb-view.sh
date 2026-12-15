cd /root/adv20/logs/other-findings
tr -d '\000' < part-b-updatevm.txt | cat -v | grep -v -E '^(boot_id|[0-9a-f]{64}|qubes-core)' | cut -c1-220
qubes-prefs updatevm
mkdir -p /root/adv20/logs/three-arm-sequence
ls /root/adv20/logs/three-arm-sequence/