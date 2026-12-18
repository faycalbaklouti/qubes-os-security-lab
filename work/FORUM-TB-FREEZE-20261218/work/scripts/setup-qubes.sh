#!/bin/bash
set -ux
qvm-clone whonix-workstation-18 e2e-tbf-ws
qvm-prefs e2e-tbf-ws kernel 6.18.64-1.fc41
qvm-create --class AppVM --template whonix-gateway-18 --label purple --prop provides_network=True --prop netvm= e2e-tbf-gw
qvm-prefs e2e-tbf-gw kernel 6.18.64-1.fc41
qvm-create --class AppVM --template e2e-tbf-ws --label red --prop template_for_dispvms=True --prop netvm=e2e-tbf-gw e2e-tbf-dvm
qvm-features e2e-tbf-dvm appmenus-dispvm 1
rpm -q qubes-core-admin-addon-whonix
qvm-ls --raw-data --fields name,class,state,template,netvm,kernel | grep -E "e2e-tbf|whonix"
qvm-prefs e2e-tbf-dvm | grep -E "memory|maxmem|vcpus|kernel|netvm|template_for|default_dispvm"
qvm-features e2e-tbf-dvm
