#!/bin/bash
# chain-main.sh: stock leftovers, 4.3.24 run, lane-patch run, then the fix builds (lane EXP-U14-ver)
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver; R=$D/rpms
rm -f /home/user/exp-u14-ver-shots/REQ
agent() { { echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"; rpm -q qubes-desktop-linux-manager; echo "\$ t03agent.py    # as user"; $D/u.sh python3 $U/t03agent.py 2>&1 | grep -v "Gtk-WARNING\|^$"; } > $D/agent-$1.log 2>&1; }

# 1. stock: remaining scenario and the device agent check
bash $U/run-t01.sh before backend > $D/t01-before-backend.log 2>&1
agent stock
echo STAGE1 > $D/chain-main.stage

# 2. the version the reporter of qubes-issues#10754 ran
bash $U/install-rpm.sh $R/qubes-desktop-linux-manager-4.3.24-1.0.u14old.fc41.noarch.rpm > $D/install-old.log 2>&1
bash $U/run-t03.sh issue-10754 > $D/t03-old-4.3.24.log 2>&1
echo STAGE2 > $D/chain-main.stage

# 3. the audit lane's own patches on 4.3.26
bash $U/install-rpm.sh $R/qubes-desktop-linux-manager-4.3.26-1.0.u14lane.fc41.noarch.rpm > $D/install-lane.log 2>&1
bash $U/run-t01.sh lane ro-cli > $D/t01-lane.log 2>&1
bash $U/run-t03.sh new-dvm internal-unset > $D/t03-lane.log 2>&1
agent lane
echo STAGE3 > $D/chain-main.stage

# 4. the fix builds
bash $U/install-rpm.sh $R/qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41.noarch.rpm $R/qubes-manager-4.3.25-1.0.u14fix.fc41.noarch.rpm > $D/install-fix.log 2>&1
bash $U/run-t01.sh after mode ro-gui ro-cli invalid dupid backend readd normal > $D/t01-after.log 2>&1
echo STAGE4a > $D/chain-main.stage
bash $U/run-t02.sh after strict-off strict-on search prohibit prohibit-empty > $D/t02-after.log 2>&1
echo STAGE4b > $D/chain-main.stage
bash $U/run-t03.sh new-dvm clone-dvm issue-10754 refused-delete internal-set internal-unset eq > $D/t03-after.log 2>&1
echo STAGE4c > $D/chain-main.stage
bash $U/run-t04.sh after mem mem-commented mem-harness mem-ok-fail updatevm proxy > $D/t04-after.log 2>&1
agent fix
echo DONE > $D/chain-main.stage
