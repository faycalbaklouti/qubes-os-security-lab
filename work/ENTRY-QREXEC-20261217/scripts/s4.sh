#!/bin/sh
cd /srv/qubes-lab/repos
echo "=== repos present?"; for d in qubes-notification-proxy qubes-whonix sdwdate-gui sdwdate qubes-mgmt-salt-dom0-virtual-machines qubes-core-admin-addon-kicksecure; do [ -d $d ] && echo "$d $(git -C $d log -1 --format=%h_%cd --date=short) $(git -C $d branch -r | grep -c release4.3)" || echo "MISSING $d"; done
echo "=== salt-written policy files (50-config etc.)"
grep -rIn --exclude-dir=.git -E "policy\.d/|50-config|/etc/qubes-rpc/policy/" qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt-dom0-update qubes-desktop-linux-manager/qubes_config qubes-core-admin-client/qubesadmin/tools 2>/dev/null | grep -v -E "/tests?/|test_" | cut -c1-200 | head -50
echo "=== u2f policy install"; grep -rIn -E "policy" qubes-app-u2f/rpm_spec qubes-app-u2f/Makefile* qubes-app-u2f/debian 2>/dev/null | head; ls qubes-app-u2f; 
echo "=== u2f policy.RegisterArgument uses"; grep -rIn --exclude-dir=.git -E "RegisterArgument" qubes-app-u2f | grep -v test | head
echo "=== qubes.repos.* policy and handler"; grep -rIn --exclude-dir=.git "qubes.repos" qubes-core-admin-linux qubes-desktop-linux-manager qubes-core-admin qubes-mgmt-salt-dom0-virtual-machines 2>/dev/null | grep -v -E "test|changelog" | cut -c1-200 | head -20
echo "=== sdwdate / whonix handlers"; find qubes-whonix sdwdate-gui sdwdate -path "*qubes-rpc*" -type f 2>/dev/null | head -30

