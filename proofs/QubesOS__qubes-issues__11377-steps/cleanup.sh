#!/bin/bash
sudo -u user qvm-shutdown --wait caller target 2>/dev/null
sudo -u user qvm-remove -f caller target 2>/dev/null
rm -f /etc/qubes/policy.d/30-test.policy
qvm-ls --raw-list | grep -Ex 'caller|target' || echo CLEAN
