#!/bin/bash
set -ux
qvm-clone whonix-workstation-18 ws-template
qvm-prefs ws-template kernel 6.18.64-1.fc41
qvm-create --class AppVM --template whonix-gateway-18 --label purple --prop provides_network=True --prop netvm= gw-offline
qvm-prefs gw-offline kernel 6.18.64-1.fc41
qvm-create --class AppVM --template ws-template --label red --prop template_for_dispvms=True --prop netvm=gw-offline ws-dvm
qvm-features ws-dvm appmenus-dispvm 1
rpm -q qubes-core-admin-addon-whonix
qvm-ls --raw-data --fields name,class,state,template,netvm,kernel | grep -E "tbf|whonix"
qvm-prefs ws-dvm | grep -E "memory|maxmem|vcpus|kernel|netvm|template_for|default_dispvm"
qvm-features ws-dvm
