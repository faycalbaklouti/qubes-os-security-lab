#!/bin/bash
# JQ21-U13: aborted unlock + detach, stock qvm-block-split cd18d423
J=/root/e2e/jq21; SRC=e2e-jq21-src; export TEMPLATE_FOR_DISPVMS=e2e-jq21-sdvm
DEV=$(qvm-block list $SRC | awk '/:loop/{print $1; exit}')
echo "=== dom0 boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0 qubes-core-admin-client | tr '\n' ' '); qvm-block-split sha256 $(sha256sum $J/qvm-block-split | cut -c1-16) (rustybird/qubes-split-dm-crypt cd18d423); $(date -u)"
printf %s correct-pass > $J/right.key; chmod 600 $J/right.key
echo "--- sanity: correct key file attaches and detaches cleanly"
echo "\$ qvm-block-split attach --key-file=/root/right.key $DEV"
$J/qvm-block-split attach --key-file=$J/right.key $DEV </dev/null; echo "exit status: $?"
qvm-ls --running --raw-data --fields name,class,state | grep '^dm-'
echo "\$ qvm-block-split detach $DEV"
$J/qvm-block-split detach $DEV; echo "exit status: $?"
for v in $(qvm-ls --running --raw-data --fields name | grep '^dm-destination-disp'); do qvm-kill $v; done
sleep 5; echo "running dm-* qubes after detach: $(qvm-ls --running --raw-data --fields name | grep -c '^dm-')"
echo "--- abort: wrong key file"
echo "\$ qvm-block-split attach --key-file=/root/wrong.key $DEV"
$J/qvm-block-split attach --key-file=$J/wrong.key $DEV </dev/null; echo "exit status: $?"
echo "\$ qvm-ls --running | grep dm-"
qvm-ls --running --raw-data --fields name,class,state | grep '^dm-'
H=$(qvm-ls --running --raw-data --fields name | grep '^dm-header-disp' | head -1)
D=$(qvm-ls --running --raw-data --fields name | grep '^dm-device-disp' | head -1)
echo "\$ qvm-run -p -u root $H 'ls -l /run/split-dm-crypt/'"
qvm-run -q -p -u root $H 'ls -l /run/split-dm-crypt/ | sed 1d | cut -c1-10,24-'
echo "\$ qvm-block list $SRC"
qvm-block list $SRC
echo "\$ qvm-block-split detach $DEV"
$J/qvm-block-split detach $DEV; echo "exit status: $?"
echo "\$ qvm-ls --running | grep dm-   # after detach"
qvm-ls --running --raw-data --fields name,class,state | grep '^dm-'
echo "--- cleanup by hand"
for v in $(qvm-ls --running --raw-data --fields name | grep '^dm-'); do qvm-kill $v; done; sleep 5
echo "dm-* qubes left: $(qvm-ls --raw-data --fields name | grep -c '^dm-')"; qvm-block list $SRC
