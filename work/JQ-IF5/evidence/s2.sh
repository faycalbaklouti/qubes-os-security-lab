#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/JQ-IF5/work
cd $W
for r in qubes-manager qubes-core-admin qubes-desktop-linux-manager qubes-mgmt-salt-dom0-qvm; do [ -d $r ] || git clone -q --depth 1 https://github.com/QubesOS/$r.git $r 2>&1 | tail -1; done
exec > $W/ctx.txt 2>&1
echo "== boot $(cat /proc/sys/kernel/random/boot_id) $(hostname) $(date -u +%FT%TZ)"
cd $W/cac
echo "######## CAC: history of the /0 skip"
git log --format='%h %ad %an %s' --date=short -S'prefixlen == 0' -- qubesadmin/firewall.py
echo "-- git show 51f77d5834cb"; git show --stat --format='%H%n%an %ad%n%n%B' 51f77d5834cb | head -60
git show 51f77d5834cb -- qubesadmin/firewall.py | head -80
echo "######## CAC: firewall.py DstHost + Rule"
sed -n '1,400p' qubesadmin/firewall.py | grep -n "" | sed -n '90,260p'
echo "######## CAC: backup/core2.py rule_from_xml_v1"
grep -n "" qubesadmin/backup/core2.py | sed -n '30,140p'
echo "######## CAC: v3-firewall.xml"; cat qubesadmin/tests/backup/v3-firewall.xml 2>/dev/null | head -40
echo "######## CAC: other netmask/0 users"; grep -rn "netmask\|0\.0\.0\.0\|::/0\|prefixlen" --include=*.py qubesadmin | grep -v "^qubesadmin/tests" | head -40
echo "######## CAC: backupcompatibility uses of firewall"; grep -n "firewall" qubesadmin/tests/backup/backupcompatibility.py | head -40
echo "######## CAC: CI"; ls -a; cat .gitlab-ci.yml 2>/dev/null | head -80; ls ci 2>/dev/null; cat run-tests 2>/dev/null | head -40; cat pyproject.toml 2>/dev/null | head -40; cat setup.cfg 2>/dev/null | head -20
echo "######## CAC: test file tail (TC_11_Firewall end)"; tail -30 qubesadmin/tests/firewall.py
echo "######## CAC: double blank lines inside classes in tests/firewall.py (existing)"; awk 'BEGIN{b=0} /^$/{b++; next} { if (b>=2 && $0 ~ /^    def /) print FILENAME":"NR": "$0; b=0 }' qubesadmin/tests/firewall.py qubesadmin/tests/tools/qvm_firewall.py
echo "######## CAC: release4.3 firewall.py rule() same?"; git show origin/release4.3:qubesadmin/firewall.py | grep -n -A8 "def rule" | head -40
echo "######## CORE-ADMIN DstHost.rule"; grep -n -B3 -A12 "class DstHost" $W/qubes-core-admin/qubes/firewall.py | head -80; grep -n -A6 "def rule" $W/qubes-core-admin/qubes/firewall.py | head -60
echo "######## QUBES-MANAGER firewall rule construction"; grep -rn "DstHost\|0\.0\.0\.0\|::/0\|firewall.Rule(" $W/qubes-manager/qubesmanager/*.py | head -40
echo "######## desktop-linux-manager firewall"; grep -rln "firewall" $W/qubes-desktop-linux-manager/qubes_config 2>/dev/null | head; grep -rn "DstHost\|0\.0\.0\.0\|::/0" $W/qubes-desktop-linux-manager/qubes_config 2>/dev/null | head -20
echo "######## salt qvm firewall"; grep -rln "firewall" $W/qubes-mgmt-salt-dom0-qvm 2>/dev/null | head; grep -rn "0\.0\.0\.0\|::/0\|dst4\|dst6" $W/qubes-mgmt-salt-dom0-qvm 2>/dev/null | head -20
cd $W/cal
echo "######## CAL: history of qubes-setup-dnat-to-ns"
git log --format='%h %ad %an %s' --date=short -- network/qubes-setup-dnat-to-ns | head -30
echo "-- git show 59736122"; git show 59736122 | head -120
echo "######## CAL: qubes-setup-dnat-to-ns at main"; grep -n "" network/qubes-setup-dnat-to-ns
echo "######## CAL: qubes-nmhook at main + history"; grep -n "" network/qubes-nmhook; git log --format='%h %ad %an %s' --date=short -- network/qubes-nmhook | head
echo "######## CAL: rc-manager / NM conf / resolved"; grep -rn "rc-manager\|resolved\|resolv.conf" --include=* -I . 2>/dev/null | grep -v "^./.git/" | grep -v "test_" | head -60
ls network | head -80
echo "######## CAL: tests + CI + packaging"; ls qubesagent; cat .gitlab-ci.yml | head -80; grep -rn "test_tools\|qubesagent/test\|unittest\|pytest" Makefile* rpm_spec/*.in debian/* ci/* run-tests* 2>/dev/null | head -40
echo "-- test_tools.py head"; sed -n '1,80p' qubesagent/test_tools.py
echo "-- who imports test_tools"; grep -rn "test_tools" --include=*.py . | head
