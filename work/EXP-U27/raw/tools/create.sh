#!/bin/bash
# EXP-U27: build the throwaway test topology in lab u27
L=/root/completion-20261212/EXP-U27; exec >> $L/create.log 2>&1
echo "=== create $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
TPL=e2e-u27-f44
set -x
qvm-create --class AppVM --template $TPL --label purple e2e-u27-up
qvm-prefs e2e-u27-up provides_network True; qvm-prefs e2e-u27-up netvm sys-net
qvm-prefs e2e-u27-up memory 600; qvm-prefs e2e-u27-up maxmem 1200
for n in e2e-u27-fwa e2e-u27-fwb; do
  qvm-create --class AppVM --template $TPL --label orange $n
  qvm-prefs $n provides_network True; qvm-prefs $n netvm e2e-u27-up
  qvm-prefs $n memory 400; qvm-prefs $n maxmem 800
done
qvm-create --class AppVM --template $TPL --label red e2e-u27-c1
qvm-prefs e2e-u27-c1 netvm e2e-u27-fwa; qvm-prefs e2e-u27-c1 memory 400; qvm-prefs e2e-u27-c1 maxmem 800
qvm-create --class AppVM --template $TPL --label red e2e-u27-c2
qvm-prefs e2e-u27-c2 virt_mode hvm; qvm-prefs e2e-u27-c2 memory 800; qvm-prefs e2e-u27-c2 maxmem 800; qvm-prefs e2e-u27-c2 netvm e2e-u27-fwa
qvm-create --class AppVM --template $TPL --label red e2e-u27-c3
qvm-prefs e2e-u27-c3 virt_mode hvm; qvm-prefs e2e-u27-c3 memory 800; qvm-prefs e2e-u27-c3 maxmem 800; qvm-prefs e2e-u27-c3 netvm e2e-u27-fwa
K3="$(qvm-prefs e2e-u27-c3 kernelopts) xen_emul_unplug=ide-disks module_blacklist=xen_netfront"
qvm-prefs e2e-u27-c3 kernelopts "$K3"
qvm-create --class AppVM --template $TPL --label blue e2e-u27-vpn
qvm-prefs e2e-u27-vpn provides_network True; qvm-prefs e2e-u27-vpn netvm e2e-u27-fwa
qvm-prefs e2e-u27-vpn memory 500; qvm-prefs e2e-u27-vpn maxmem 1000
qvm-service e2e-u27-vpn network-manager on
qvm-create --class AppVM --template $TPL --label blue e2e-u27-vc
qvm-prefs e2e-u27-vc netvm e2e-u27-vpn; qvm-prefs e2e-u27-vc memory 400; qvm-prefs e2e-u27-vc maxmem 800
qvm-create --class AppVM --template whonix-workstation-18 --label red e2e-u27-ws
qvm-prefs e2e-u27-ws netvm sys-whonix; qvm-prefs e2e-u27-ws memory 600; qvm-prefs e2e-u27-ws maxmem 1000
for n in e2e-u27-up e2e-u27-fwa e2e-u27-fwb e2e-u27-c1 e2e-u27-c2 e2e-u27-c3 e2e-u27-vpn e2e-u27-vc e2e-u27-ws; do qvm-prefs $n qrexec_timeout 600; done
for c in e2e-u27-c1 e2e-u27-c2 e2e-u27-c3; do
  qvm-firewall $c reset
  qvm-firewall $c add accept dst4=203.0.113.10/32 proto=udp dstports=9999
  qvm-firewall $c add drop
  qvm-firewall $c del --rule-no 0
  qvm-firewall $c list
done
qvm-firewall e2e-u27-vpn reset
qvm-firewall e2e-u27-vpn add accept dsthost=192.0.2.51
qvm-firewall e2e-u27-vpn del --rule-no 0
qvm-firewall e2e-u27-vpn list
set +x
qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,NETVM,VIRT_MODE,IP | grep e2e-u27
echo CREATE_DONE
