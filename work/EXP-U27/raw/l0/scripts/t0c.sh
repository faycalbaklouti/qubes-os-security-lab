. /root/completion-20261212/EXP-U27/tools/lib.sh
newtest t0-baseline3
sniff_start; probe_start e2e-u27-c1 20; probe_start e2e-u27-vc 20
sleep 23
probe_stop e2e-u27-c1; probe_stop e2e-u27-vc; sniff_stop
summ
