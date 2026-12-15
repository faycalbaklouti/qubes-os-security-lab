. /root/completion-20261212/EXP-U27/tools/lib.sh
newtest t0-baseline
sniff_start; probe_start e2e-u27-c1 25; probe_start e2e-u27-vc 25
sleep 28
probe_stop e2e-u27-c1; probe_stop e2e-u27-vc; sniff_stop
nftdump e2e-u27-fwa baseline; nftdump e2e-u27-vpn baseline; nftdump e2e-u27-up baseline
summ
head -5 $D/probe-e2e-u27-c1.log; head -5 $D/probe-e2e-u27-vc.log; wc -l $D/sniff.log
