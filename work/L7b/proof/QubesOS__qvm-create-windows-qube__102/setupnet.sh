#!/bin/bash
# setupnet.sh: throwaway NetVM for the install.sh runs on this host (no uplink exists here)
Q=/root/e2e/L7/qw
$Q qvm-check -q e2e-l7-net 2>/dev/null || $Q qvm-create --class AppVM --template e2e-l7-tpl --label red --prop provides_network=True --prop memory=400 e2e-l7-net
$Q qvm-prefs e2e-l7-net provides_network
