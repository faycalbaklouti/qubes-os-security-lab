#!/bin/bash
cd /root/rccal || exit 1
rm -f logs/run712h.done
bash arm712b.sh patched-hand4 arch-patched-hand4 /root/rccal/pkgs-patched4 hand > logs/run2/arm-patched-hand4.log 2>&1
echo "RUN712H_DONE $(date -u +%FT%TZ)" > logs/run712h.done
