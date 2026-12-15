#!/bin/bash
cd /root/rccal || exit 1
rm -f logs/run712k.done
mv logs/run3/arm-full-upgrade.log logs/run3/arm-full-upgrade-retry-timeout.log
bash full712i.sh
echo "RUN712K_DONE $(date -u +%FT%TZ)" > logs/run712k.done
