#!/bin/bash
# assemble.sh: build the five proof folders under $W/stage (lane EXP-U14-ver)
set -eu
W=/srv/qubes-lab/runs/EXP-U14-ver; LAB=/srv/e2e/exp-u14-ver-1; D0=$LAB/d0
DL=$W/dom0-logs; S=$W/stage; SH=$LAB/work/shots; DRV=$LAB/work/drv
rm -rf $DL $S; mkdir -p $DL $S
$D0 "cd /root/completion-20261212/EXP-U14-ver && tar cf - *.log *.out u.sh SWAP.log 2>/dev/null" | tar xf - -C $DL
ls $DL | wc -l

sect() { # sect <log> <scenario...>: header + the named "=== name:" blocks
  local f=$1; shift
  awk 'NR==1,/^$/' "$f"
  for s in "$@"; do awk -v s="=== $s:" 'index($0, s)==1 {p=1} p && /^=== / && index($0, s)!=1 {p=0} p' "$f"; done
}
unitlog() { # unitlog <dlm|qm> <lane-test-pattern or ->
  local k=$1 pat=$2
  echo "# Unit tests, formatter and linter (Fedora 41 container on the build host; upstream test suites of the repository)"
  echo "# Each block: the tree that was tested, then the last lines of the pytest output."
  if [ $k = dlm ]; then
    for n in main-stock main-fix release4.3-stock release4.3-fix v4.3.26-stock v4.3.26-fix; do
      echo; echo "\$ unit.sh qubes-desktop-linux-manager <$n> qubes_config/tests qui/tests"; cat $W/logs/unit-dlm-$n.log; done
    echo; echo "# v4.3.26 tag: failing tests without the commits vs with the commits"
    diff <(grep "^FAILED" $W/logs/unit-dlm-v4.3.26-stock.log | sed 's/ - .*//' | sort) <(grep "^FAILED" $W/logs/unit-dlm-v4.3.26-fix.log | sed 's/ - .*//' | sort) && echo "identical set of 11 failing tests (test_disposables.py, test_global_config.py)"
    echo; echo "# black and pylint with the repository settings, changed files, main + the commits"; cat $W/logs/black-pylint-dlm-main-fix.log
  else
    for n in main-stock main-fix v4.3.25-stock v4.3.25-fix; do
      echo; echo "\$ unit.sh qubes-manager <$n> qubesmanager/tests/test_vm_settings.py"; cat $W/logs/unit-qm-$n.log; done
  fi
  if [ "$pat" != - ]; then
    echo; echo "# Regression tests written for these cases during the audit (scripts/), on main and on main + the commits"
    grep "^## \|$pat" $W/logs/lane-tests-on-main-stock-and-fix.log | grep -v "^## qubes-$( [ $k = dlm ] && echo manager || echo desktop-linux-manager) " 
  fi
}
common() { # common <dir> <dlm|qm>
  mkdir -p $1/logs $1/shots $1/patches $1/scripts
  { cat $DL/install-fix.log; echo; echo "# afterwards: back to the official packages"; cat $DL/restore-stock.log; echo; echo "# every package swap in this lab dom0"; cat $DL/SWAP.log; } > $1/logs/install.log
  cp $DL/u.sh $DRV/install-rpm.sh $W/rpm-build.sh $W/unit.sh $1/scripts/
}

# --- P1: Global Config device rules
P=$S/QubesOS__qubes-desktop-linux-manager__global-config-device-rules-merged; common $P dlm
cp $DL/t01-before.log $P/logs/before-4.3.26.log; cp $DL/t01-after.log $P/logs/after-fix.log
{ cat $DL/install-lane.log; echo; cat $DL/t01-lane.log; } > $P/logs/earlier-patch-read-only.log
{ unitlog dlm test_exp_u14_01; echo; cat $W/logs/conflict-check-10896.log; echo; cat $W/logs/unit-dlm-main-10896-plus-fix.log; } > $P/logs/unit-tests.log
cp $W/out/P1/*.patch $P/patches/; cp $DRV/t01.py $DRV/run-t01.sh $DRV/asg.py $P/scripts/
cp $W/lane-tests/test_exp_u14_01_device_attachments.py $P/scripts/test_device_rules.py
for s in before-mode-1-loaded before-mode-3-saved after-mode-1-loaded after-mode-3-saved before-dupid-1-device-dropdown after-dupid-1-device-dropdown; do cp $SH/$s.png $P/shots/; done

# --- P2: Qube Settings strict reset
P=$S/QubesOS__qubes-manager__settings-pci-strict-reset; common $P qm
sect $DL/t02-before.log strict-off strict-on > $P/logs/before-4.3.25.log; sect $DL/t02-after.log strict-off strict-on > $P/logs/after-fix.log
unitlog qm test_exp_u14_02 > $P/logs/unit-tests.log
cp $W/out/P2/*.patch $P/patches/; cp $DRV/t02.py $DRV/run-t02.sh $DRV/asg.py $P/scripts/
cp $W/lane-tests/test_exp_u14_02_strict_reset_pci.py $P/scripts/test_strict_reset.py
for s in before-strict-off-strict-reset-dialog-1 after-strict-off-strict-reset-dialog-1; do cp $SH/$s.png $P/shots/; done

# --- P5: Qube Settings search and prohibit-start
P=$S/QubesOS__qubes-manager__settings-search-prohibit-start; common $P qm
sect $DL/t02-before.log search prohibit prohibit-empty > $P/logs/before-4.3.25.log; sect $DL/t02-after.log search prohibit prohibit-empty > $P/logs/after-fix.log
unitlog qm test_exp_u14_05 > $P/logs/unit-tests.log
cp $W/out/P5/*.patch $P/patches/; cp $DRV/t02.py $DRV/run-t02.sh $P/scripts/
cp $W/lane-tests/test_exp_u14_05_settings_regex_and_prohibit_start.py $P/scripts/test_search_and_prohibit_start.py
for s in before-search-message-box after-search-typed-bracket; do cp $SH/$s.png $P/shots/; done

# --- P4: Global Config memory and updates
P=$S/QubesOS__qubes-desktop-linux-manager__global-config-memory-update-values; common $P dlm
cp $DL/t04-before.log $P/logs/before-4.3.26.log; cp $DL/t04-after.log $P/logs/after-fix.log; cp $DL/qmemman-commented-key.log $DL/memory-field-screenshots.log $P/logs/
unitlog dlm test_exp_u14_04 > $P/logs/unit-tests.log
cp $W/out/P4/*.patch $P/patches/; cp $DRV/t04.py $DRV/t04h.py $DRV/run-t04.sh $P/scripts/
cp $W/lane-tests/test_exp_u14_04_global_config_qmemman_updates.py $P/scripts/test_memory_and_updates.py
for s in before-scrolled-mem-1-after-first-apply after-scrolled-mem-1-after-first-apply; do cp $SH/$s.png $P/shots/; done

# --- P3: devices widget
P=$S/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754; common $P dlm
{ cat $DL/install-official-4.3.24.log; echo; cat $DL/t03-official-4.3.24.log; } > $P/logs/official-4.3.24.log
cp $DL/t03-before.log $P/logs/before-4.3.26.log; cp $DL/t03-after.log $P/logs/after-fix.log
cp $DL/tray-before.log $DL/tray-after.log $P/logs/
$D0 "cat /root/completion-20261212/EXP-U14-ver/tray-events.log" > $P/logs/tray-events.log
{ echo "# stock 4.3.26"; cat $DL/agent-stock.log; echo; echo "# 4.3.26 with the earlier patch that returns @dispvm:<name>"; cat $DL/agent-lane.log; echo; echo "# 4.3.26 with the commits in patches/ (the agent is not changed)"; cat $DL/agent-fix.log; } > $P/logs/device-agent-check.log
{ cat $DL/install-lane.log; echo; cat $DL/t03-lane.log; } > $P/logs/earlier-patch.log
unitlog dlm - > $P/logs/unit-tests.log
cp $W/out/P3/*.patch $P/patches/; cp $DRV/t03.py $DRV/run-t03.sh $DRV/t03agent.py $DRV/tray.sh $P/scripts/
for s in tray-before-1-before-removal tray-before-2-after-refused-removal tray-after-1-before-removal tray-after-2-after-refused-removal; do cp $SH/$s.png $P/shots/; done

for r in P1:QubesOS__qubes-desktop-linux-manager__global-config-device-rules-merged P2:QubesOS__qubes-manager__settings-pci-strict-reset P3:QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754 P4:QubesOS__qubes-desktop-linux-manager__global-config-memory-update-values P5:QubesOS__qubes-manager__settings-search-prohibit-start; do
  [ -f $W/readme/${r%%:*}.md ] && cp $W/readme/${r%%:*}.md $S/${r#*:}/README.md
done
cd $S && for d in */; do echo "$d: $(find $d -type f | wc -l) files, $(du -sh $d | cut -f1)"; done
grep -rIl "ip-172\|aws4\|/srv/e2e\|ubuntu@" . | head -20 || true
