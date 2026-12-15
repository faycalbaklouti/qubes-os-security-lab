for q in e2e-u27-up e2e-u27-fwa e2e-u27-vpn e2e-u27-c1 e2e-u27-vc; do s=$(date +%s.%N); r=$(timeout 40 qvm-run -p -u root $q 'echo ok; cat /proc/loadavg; free -m | sed -n 2p' 2>&1 | tr '\n' ' '); e=$(date +%s.%N); echo "$q [$(echo "$e - $s" | bc)s] $r"; done
xl list; xl info | grep -E 'free_memory'; cat /proc/loadavg
ls -la /root/completion-20261212/EXP-U27/runs/t0-baseline/
