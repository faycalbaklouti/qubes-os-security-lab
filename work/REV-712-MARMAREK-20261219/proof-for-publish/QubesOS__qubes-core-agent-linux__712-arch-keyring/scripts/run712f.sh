#!/bin/bash
cd /root/rccal || exit 1
rm -f logs/run712f.done
while pgrep -f "full712b.sh" >/dev/null; do sleep 15; done
bash arm712n.sh patched4 arch-patched4 /root/rccal/pkgs-patched4 > logs/run2/arm-patched4-nonroot.log 2>&1
echo "RUN712F_DONE $(date -u +%FT%TZ)" > logs/run712f.done
