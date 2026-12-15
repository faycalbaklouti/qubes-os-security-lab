#!/bin/bash
# chain-f.sh: extra runs on the fix builds (lane EXP-U14-ver)
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver
rm -f /home/user/exp-u14-ver-shots/REQ
bash $U/run-t03.sh preload > $D/t03-after-preload.log 2>&1
bash $U/run-t04.sh after mem mem-commented mem-harness mem-ok-fail updatevm proxy > $D/t04-after.log 2>&1
echo DONE > $D/chain-f.stage
