#!/bin/bash
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U13-ver
cd $L/src/qubes-builderv2
H=$(git rev-parse --short HEAD)
rm -rf $L/tar; mkdir -p $L/tar/stock $L/tar/fixed
git archive HEAD | tar -C $L/tar/stock -x
echo "main $H (stock)" > $L/tar/stock/.tree-label
git archive HEAD | tar -C $L/tar/fixed -x
cp qubesbuilder/executors/qubes.py $L/tar/fixed/qubesbuilder/executors/qubes.py
echo "main $H + fix01-qubes-executor.patch" > $L/tar/fixed/.tree-label
tar -C $L/tar/stock -czf $L/tar/qb-stock.tgz .
tar -C $L/tar/fixed -czf $L/tar/qb-fixed.tgz .
ls -la $L/tar/*.tgz
