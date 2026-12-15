#!/bin/bash
# EXP-U27-ver: install-form of the finding-02 files. The Fedora package ships network-proxy-setup.sh with the
# shebang rewritten to /usr/bin/sh; everything else equals git. So: stock = the shipped file, reviewed = shipped file + the hunk.
set -u
W=/srv/qubes-lab/runs/EXP-U27-ver; S=$W/build/agent/x/usr/lib/qubes/init/network-proxy-setup.sh
mkdir -p $W/f2/repo-form
cp -n $W/f2/stock/network-proxy-setup.sh $W/f2/repo-form/stock-network-proxy-setup.sh
cp -n $W/f2/reviewed/network-proxy-setup.sh $W/f2/repo-form/reviewed-network-proxy-setup.sh
cp $S $W/f2/stock/network-proxy-setup.sh
sed '1s|^#!/bin/sh$|#!/usr/bin/sh|' $W/f2/repo-form/reviewed-network-proxy-setup.sh > $W/f2/reviewed/network-proxy-setup.sh
echo "--- stock install-form vs reviewed install-form:"; diff -u $W/f2/stock/network-proxy-setup.sh $W/f2/reviewed/network-proxy-setup.sh
echo "--- hunk identical to the commit's hunk:"; diff <(diff $W/f2/repo-form/stock-network-proxy-setup.sh $W/f2/repo-form/reviewed-network-proxy-setup.sh) <(diff $W/f2/stock/network-proxy-setup.sh $W/f2/reviewed/network-proxy-setup.sh) && echo SAME_HUNK
sha256sum $W/f2/stock/* $W/f2/reviewed/* $W/f2/requires/* $W/f2/repo-form/*
