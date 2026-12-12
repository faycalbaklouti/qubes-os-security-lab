#!/bin/bash
# dom0 (bare-metal-lab): advisory 05 run. Usage: run-fw05.sh <label>   (fw template decides stock/patched)
L=$1
CAPF="host 198.51.100.77"
echo "### run $L  $(date -u +%FT%TZ)  host=$(hostname) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "### xen $(xl info | awk '/xen_version/{print $3}')  dom0 kernel $(uname -r)  qubes-core-dom0 $(rpm -q qubes-core-dom0)"
for vm in e2e-b2b-net e2e-b2b-fw e2e-b2b-cli; do qvm-start --skip-if-running $vm; done
qvm-run -q --pass-io e2e-b2b-cli 'cat > /tmp/send.py' < /root/e2e/B2B/send.py
echo "### fw template: $(qvm-prefs e2e-b2b-fw template); in fw: $(qvm-run -p e2e-b2b-fw 'rpm -q qubes-core-agent; md5sum /usr/lib/python3.14/site-packages/qubesagent/firewall.py; uname -r; cat /proc/sys/kernel/random/boot_id' | tr '\n' ' ')"
sh_cap() { # $1 label; captures 8s in net on all vifs while $2 runs (dom0 cmd)
  qvm-run -q -u root e2e-b2b-net "rm -f /tmp/cap.txt /tmp/cap.err; systemd-run -q --collect sh -c 'timeout 8 tcpdump -n -l -i any \"$CAPF\" > /tmp/cap.txt 2>/tmp/cap.err'"
  sleep 2; eval "$2"; sleep 7
  echo "--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): $1"
  qvm-run -p -u root e2e-b2b-net 'cat /tmp/cap.txt; grep -E "captured" /tmp/cap.err'
}
echo; echo '$ qvm-firewall e2e-b2b-cli reset; qvm-firewall e2e-b2b-cli del accept; qvm-firewall e2e-b2b-cli add drop'
qvm-firewall e2e-b2b-cli reset; qvm-firewall e2e-b2b-cli del accept; qvm-firewall e2e-b2b-cli add drop; sleep 3
echo '$ qvm-firewall e2e-b2b-cli list'; qvm-firewall e2e-b2b-cli list
echo; echo "## A. qubes-firewall running, client rule is drop"
qvm-run -p -u root e2e-b2b-fw 'systemctl is-active qubes-firewall'
sh_cap "A (service running)" "qvm-run -p e2e-b2b-cli 'python3 /tmp/send.py 3 0.5'"
echo; echo "## B. after systemctl stop qubes-firewall in e2e-b2b-fw"
echo '$ (in e2e-b2b-fw) systemctl stop qubes-firewall; systemctl is-active qubes-firewall; nft list tables; nft list chain ip qubes-firewall forward; nft list chain ip qubes-firewall qubes-forward'
qvm-run -p -u root e2e-b2b-fw 'systemctl stop qubes-firewall; systemctl is-active qubes-firewall; nft list tables; nft list chain ip qubes-firewall forward 2>&1; nft list chain ip qubes-firewall qubes-forward 2>&1'
sh_cap "B (service stopped)" "qvm-run -p e2e-b2b-cli 'python3 /tmp/send.py 3 0.5'"
echo '$ qvm-firewall e2e-b2b-cli list   (dom0 still shows)'; qvm-firewall e2e-b2b-cli list
echo; echo "## C. start again: rules come back"
qvm-run -p -u root e2e-b2b-fw 'systemctl start qubes-firewall; systemctl is-active qubes-firewall'
sleep 2
sh_cap "C (service started again)" "qvm-run -p e2e-b2b-cli 'python3 /tmp/send.py 3 0.5'"
echo; echo "## D. restart race: client sends every 20 ms while e2e-b2b-fw runs systemctl restart qubes-firewall 5 times"
sh_cap "D (5 restarts)" "qvm-run -q e2e-b2b-cli 'systemd-run --user -q --collect python3 /tmp/send.py 80 0.02'; sleep 1; qvm-run -p -u root e2e-b2b-fw 'for i in 1 2 3 4 5; do systemctl restart qubes-firewall; done; systemctl is-active qubes-firewall'"
echo; echo "## E. regression: accept rule lets traffic through, then drop again blocks it, with the service running"
qvm-firewall e2e-b2b-cli reset; sleep 3; echo '$ qvm-firewall e2e-b2b-cli reset; qvm-firewall e2e-b2b-cli list'; qvm-firewall e2e-b2b-cli list
sh_cap "E1 (rule accept)" "qvm-run -p e2e-b2b-cli 'python3 /tmp/send.py 3 0.5'"
qvm-firewall e2e-b2b-cli del accept; qvm-firewall e2e-b2b-cli add drop; sleep 3; echo '$ qvm-firewall e2e-b2b-cli del accept; add drop'
sh_cap "E2 (rule drop again)" "qvm-run -p e2e-b2b-cli 'python3 /tmp/send.py 3 0.5'"
echo '$ (in e2e-b2b-fw) journalctl -u qubes-firewall -b --no-pager | grep -ciE "error|traceback"'
qvm-run -p -u root e2e-b2b-fw 'journalctl -u qubes-firewall -b --no-pager | grep -ciE "error|traceback"; systemctl is-active qubes-firewall'
echo "### end $L $(date -u +%FT%TZ)"
