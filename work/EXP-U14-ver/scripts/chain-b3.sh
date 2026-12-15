#!/bin/bash
# chain-b3.sh: stock packages, every scenario once more with the final scripts (lane EXP-U14-ver)
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver
rm -f /home/user/exp-u14-ver-shots/REQ
agent() { { echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"; rpm -q qubes-desktop-linux-manager; echo "\$ t03agent.py    # as user"; $D/u.sh python3 $U/t03agent.py 2>&1 | grep -v "Gtk-WARNING\|^$"; } > $D/agent-$1.log 2>&1; }
rpm -q qubes-desktop-linux-manager qubes-manager > $D/chain-b3.versions
bash $U/run-t01.sh before mode ro-gui ro-cli invalid dupid backend readd normal > $D/t01-before.log 2>&1
echo STAGE1 > $D/chain-b3.stage
bash $U/run-t02.sh before strict-off strict-on search prohibit prohibit-empty > $D/t02-before.log 2>&1
echo STAGE2 > $D/chain-b3.stage
bash $U/run-t03.sh new-dvm clone-dvm issue-10754 refused-delete internal-set internal-unset preload eq > $D/t03-before.log 2>&1
agent stock
echo DONE > $D/chain-b3.stage
