#!/bin/bash
# dom0: create the throwaway qubes of this lane. Undone by cleanup.sh.
set -eu
create() {
    qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red "$1"
    qvm-prefs "$1" vcpus "$2"
    qvm-prefs "$1" memory "$3"
    qvm-prefs "$1" maxmem 0
    qvm-prefs "$1" include_in_backups False
}
create gnttab-test-victim 1 1200
create gnttab-test-peer 2 1200
create gnttab-test-net 2 800
create gnttab-test-client 2 1000
qvm-prefs gnttab-test-victim netvm ''
qvm-prefs gnttab-test-peer netvm ''
qvm-prefs gnttab-test-net netvm ''
qvm-prefs gnttab-test-net provides_network True
qvm-features gnttab-test-net service.network-manager ''
qvm-prefs gnttab-test-client netvm gnttab-test-net
qvm-ls --raw-data --fields NAME,STATE,VCPUS,MEMORY,NETVM,KERNEL | grep gnttab-test
