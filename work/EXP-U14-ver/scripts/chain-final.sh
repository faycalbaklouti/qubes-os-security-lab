#!/bin/bash
# chain-final.sh: the final fix builds: every scenario again, then back to the stock packages (lane EXP-U14-ver)
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver; R=$D/rpms; O=$D/official
rm -f /home/user/exp-u14-ver-shots/REQ
agent() { { echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"; rpm -q qubes-desktop-linux-manager; echo "\$ t03agent.py    # as user"; $D/u.sh python3 $U/t03agent.py 2>&1 | grep -v "Gtk-WARNING\|^$"; } > $D/agent-$1.log 2>&1; }
bash $U/install-rpm.sh $R/qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41.noarch.rpm $R/qubes-manager-4.3.25-1.0.u14fix.fc41.noarch.rpm > $D/install-fix.log 2>&1
bash $U/run-t01.sh after mode ro-gui ro-cli invalid dupid backend readd normal > $D/t01-after.log 2>&1
echo STAGE1 > $D/chain-final.stage
bash $U/run-t02.sh after strict-off strict-on search prohibit prohibit-empty > $D/t02-after.log 2>&1
echo STAGE2 > $D/chain-final.stage
bash $U/run-t03.sh new-dvm clone-dvm issue-10754 refused-delete internal-set internal-unset preload eq > $D/t03-after.log 2>&1
echo STAGE3 > $D/chain-final.stage
bash $U/run-t04.sh after mem mem-commented mem-harness mem-ok-fail updatevm proxy > $D/t04-after.log 2>&1
agent fix
bash $U/tray.sh after > $D/tray-after.log 2>&1
echo STAGE4 > $D/chain-final.stage
# back to the stock packages
bash $U/install-rpm.sh $O/qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm $O/qubes-manager-4.3.25-1.fc41.noarch.rpm > $D/restore-stock.log 2>&1
{ echo "\$ rpm -V qubes-desktop-linux-manager qubes-manager"; rpm -V qubes-desktop-linux-manager qubes-manager && echo "  (no differences)"; } >> $D/restore-stock.log 2>&1
echo DONE > $D/chain-final.stage
