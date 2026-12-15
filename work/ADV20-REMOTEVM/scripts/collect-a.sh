#!/bin/bash
# Pack this lane's logs and setup files from the lab dom0 into one tarball on stdout.
cd /root/adv20 || exit 1
cp /etc/qubes/policy.d/30-adv20.policy files/30-adv20.policy.installed 2> /dev/null
tar -czf - logs files/30-adv20.policy.installed files/test.Where files/test.WhoAmI setup-a.log update-check2.log 2> /dev/null
