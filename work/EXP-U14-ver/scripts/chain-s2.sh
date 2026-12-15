#!/bin/bash
# chain-s2.sh: stock packages: tray menu check, Global Config General/Updates rerun (lane EXP-U14-ver)
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver
rm -f /home/user/exp-u14-ver-shots/REQ
bash $U/tray.sh before > $D/tray-before.log 2>&1
echo STAGE1 > $D/chain-s2.stage
bash $U/run-t04.sh before mem mem-commented mem-harness mem-ok-fail updatevm proxy > $D/t04-before.log 2>&1
echo DONE > $D/chain-s2.stage
