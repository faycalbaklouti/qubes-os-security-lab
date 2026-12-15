#!/bin/bash
cd /root/rccal || exit 1
rm -f logs/run712i.done
mkdir -p logs/run3
for t in arch-control arch-control2 arch-patched arch-patched-hand arch-patched4 arch-patched-hand4 arch-together arch-together4; do
    qvm-kill "$t" >/dev/null 2>&1; qvm-remove -f "$t" >/dev/null 2>&1 && echo "removed old clone $t"
done > logs/run3/cleanup.log 2>&1
bash arm712b.sh patched5 arch-patched5 /root/rccal/pkgs-patched5 > logs/run3/arm-patched.log 2>&1
bash arm712n.sh nonroot5 arch-nonroot5 /root/rccal/pkgs-patched5 > logs/run3/arm-patched-nonroot.log 2>&1
bash arm712b.sh hand5 arch-hand5 /root/rccal/pkgs-patched5 hand > logs/run3/arm-patched-hand.log 2>&1
bash flow712.sh together5 arch-together5 /root/rccal/pkgs-patched5 > logs/run3/arm-together.log 2>&1
bash full712i.sh
echo "RUN712I_DONE $(date -u +%FT%TZ)" > logs/run712i.done
