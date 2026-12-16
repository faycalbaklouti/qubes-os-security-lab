#!/bin/bash
# setupnet.sh: throwaway net qube for the install.sh runs (this host has no uplink for qubes)
qvm-check -q e2e-rv3w-net 2>/dev/null || qvm-create --class AppVM --template e2e-rv3w-ftpl --label red --prop provides_network=True --prop memory=400 e2e-rv3w-net
qvm-prefs e2e-rv3w-net provides_network
