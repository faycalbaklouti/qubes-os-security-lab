#!/bin/bash
cd /root/rccal || exit 1
rm -f logs/run712j.done
mv logs/run3/arm-full-upgrade.log logs/run3/arm-full-upgrade-timeout.log
bash full712i.sh
echo "RUN712J_DONE $(date -u +%FT%TZ)" > logs/run712j.done
