cat > /root/adv20/run/phase2.sh <<'EOS'
#!/bin/bash
L=/root/adv20/logs
exec > $L/phase2.progress 2>&1
date -u +%T
bash /root/adv20/run/poc-partb.sh > $L/arm1-stock/part-b-impact.txt 2>&1; echo "partb done $(date -u +%T)"
bash /root/adv20/run/poc-h0203-h0204.sh > $L/arm1-stock/dispvm-token-cases.txt 2>&1; echo "tokens done $(date -u +%T)"
mkdir -p $L/arm1b-stock-rebuild $L/arm2-fixed
bash /root/adv20/run/swap-rpm.sh stock > $L/arm1b-stock-rebuild/install.txt 2>&1; echo "swap stock done $(date -u +%T)"
bash /root/adv20/run/run-arm.sh arm1b-stock-rebuild kit-only > /dev/null 2>&1; echo "kit on stock rebuild done $(date -u +%T)"
bash /root/adv20/run/swap-rpm.sh fixed > $L/arm2-fixed/install.txt 2>&1; echo "swap fixed done $(date -u +%T)"
bash /root/adv20/run/run-arm.sh arm2-fixed > /dev/null 2>&1; echo "arm2 non-interactive done $(date -u +%T)"
echo PHASE2_DONE
EOS
chmod +x /root/adv20/run/phase2.sh
( setsid nohup /root/adv20/run/phase2.sh > /dev/null 2>&1 < /dev/null & )
echo phase2 started