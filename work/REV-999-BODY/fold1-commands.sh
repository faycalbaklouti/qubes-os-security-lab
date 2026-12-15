# As root in dom0, run.sh made the three runs (stock, with the commit, stock again) with the package
# swaps and every check below, then hold.sh made the 10-minute run. Their commands, written out:

# Test bed, all from fedora-44-xfce: test-up provides network and answers the pings, test-fw is the
# net qube of the others and runs qubes-firewall, test-dvm is a disposable template.
O="-q -l red --property qrexec_timeout=300 --property memory=400 --property maxmem=400"
qvm-create $O -C AppVM -t fedora-44-xfce --property provides_network=True --property netvm= test-up
qvm-create $O -C AppVM -t fedora-44-xfce --property provides_network=True --property netvm=test-up test-fw
qvm-service test-fw qubes-firewall on
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-work
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw --property template_for_dispvms=True test-dvm
qvm-start -q test-up; qvm-start -q test-fw; qvm-start -q test-work
qvm-run -q -p --no-gui -u root test-fw 'nft add table inet e2ecnt; nft add counter inet e2ecnt cicmp;
  nft add chain inet e2ecnt post "{ type filter hook postrouting priority 300; policy accept; }";
  nft add rule inet e2ecnt post oifname eth0 icmp type echo-request counter name cicmp'

# A rule that accepts ICMP for $2 seconds, then a drop rule. The reset leaves the default accept
# rule as rule 0, and the last command deletes it.
rules() {
  qvm-firewall $1 reset
  qvm-firewall $1 add action=accept proto=icmp expire=+$2
  qvm-firewall $1 add action=drop
  qvm-firewall $1 del --rule-no 0
}

# Commands for cases A and B. A: the running qube test-work gets a rule for 100 s, then qubesd restarts.
rules test-work 100
systemctl restart qubesd
# B: a named disposable is created while its disposable template has a rule for 150 s.
rules test-dvm 150
qvm-create $O -C DispVM -t test-dvm --property netvm=test-fw test-disp
qvm-start -q test-disp

# Each check prints what qubesd lists, what the net qube enforces, and a ping counted by the nft
# counter in test-fw (test-disp the same way):
qvm-firewall test-work list
qvm-run -q -p --no-gui -u root test-fw 'qubesdb-multiread /qubes-firewall/10.137.0.15/'
qvm-run -q -p --no-gui -u root test-work 'ping -c 3 -i 0.5 -W 1 10.137.0.11'
# and from dom0, every 0.2 s from 10 s before to 25 s after each expiry:
qubesdb-multiread -d test-fw /qubes-firewall/10.137.0.15/

# Regression checks, "still works 1-5" in the logs, each followed by the checks above.
# 1, a temporary rule ends on time without a restart:
rules test-work 20
# 2, permanent rules apply at once:
qvm-firewall test-work reset; qvm-firewall test-work add --before 0 action=drop proto=icmp
qvm-firewall test-work reset
# 3, a qube gets its rules when it starts:
qvm-firewall test-work add --before 0 action=drop proto=icmp
qvm-shutdown -q --wait --timeout 90 test-work; qvm-start -q test-work
qvm-firewall test-work reset
# 4, qubes removed while a 25 s rule is pending:
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-gone
rules test-gone 25
rules test-dvm 25
qvm-create $O -C DispVM -t test-dvm --property netvm=test-fw test-gone2
G=$(date +%s); qvm-remove -f test-gone test-gone2
sleep 32
journalctl -u qubesd --since "@$G" -o short-iso --no-pager | grep -c 'Exception in callback'
qvm-firewall test-dvm reset
# 5, qubesd starts although a firewall.xml can't be loaded:
qvm-create $O -C AppVM -t fedora-44-xfce --property netvm=test-fw test-bad
echo '<firewall version="3"/>' > /var/lib/qubes/appvms/test-bad/firewall.xml
systemctl restart qubesd
qvm-ls --raw-list | wc -l; qvm-firewall test-bad list
# hold.sh, the 10-minute run, then makes the checks 60, 300 and 600 s after the rule expires:
rules test-work 40
systemctl restart qubesd

# The first line of each run (host, Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66-2) is left
# out here. It is in the raw logs.
