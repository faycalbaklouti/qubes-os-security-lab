#!/bin/bash
for v in $(qvm-ls --raw-list | grep "^e2e-l4-" | grep -v "^e2e-l4-t7"); do qvm-remove -f $v; done
for v in $(qvm-ls --raw-list | grep "^e2e-l4-t7"); do qvm-remove -f $v; done
qvm-ls --raw-list | grep "^e2e-l4-" | sed "s/^/LEFT: /"
rm -rf rpms; echo cleanup done
