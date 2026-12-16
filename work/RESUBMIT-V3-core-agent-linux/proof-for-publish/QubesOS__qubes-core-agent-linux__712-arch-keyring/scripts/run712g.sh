#!/bin/bash
cd /root/rccal || exit 1
rm -f logs/run712g.done logs/full712g.done
while pgrep -f "run712f.sh" >/dev/null; do sleep 15; done
bash flow712.sh together4 arch-together4 /root/rccal/pkgs-patched4 > logs/run2/arm-together-final.log 2>&1
bash full712g.sh
echo "RUN712G_DONE $(date -u +%FT%TZ)" > logs/run712g.done
