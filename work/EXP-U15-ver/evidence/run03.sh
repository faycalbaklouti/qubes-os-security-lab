#!/bin/bash
cd /root/completion-20261212/EXP-U15-ver
bash gw-up.sh < /dev/null > low/gateway-start-for-03.log 2>&1
./low.sh f03g f03w < /dev/null
echo "$(date -u +%FT%TZ) RUN03_DONE" >> low/steps.log
