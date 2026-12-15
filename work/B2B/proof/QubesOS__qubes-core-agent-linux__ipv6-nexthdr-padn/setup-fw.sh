#!/bin/bash
# dom0 (bare-metal-lab): set up templates and qubes for the firewall tests. Lane B2B.
set -e
R=/root/e2e/B2B/rpms
put() { qvm-run -q --pass-io -u root "$1" "cat > /root/$(basename $2)" < "$2"; }
qvm-start --skip-if-running e2e-b2b-tpl
for f in tcpdump-4.99.6-3.fc44.x86_64.rpm libpcap-1.10.7-1.fc44.x86_64.rpm; do put e2e-b2b-tpl $R/$f; done
qvm-run -p -u root e2e-b2b-tpl 'cd /root && dnf -y -q --disablerepo="*" install ./tcpdump-*.rpm && rm -f /root/*.rpm; rpm -q tcpdump qubes-core-agent'
qvm-shutdown --wait e2e-b2b-tpl
qvm-clone -q e2e-b2b-tpl e2e-b2b-tplp
qvm-create -q -t e2e-b2b-tpl -l red e2e-b2b-net --prop provides_network=True --prop netvm= --prop memory=600 --prop maxmem=0
qvm-create -q -t e2e-b2b-tpl -l orange e2e-b2b-fw --prop provides_network=True --prop netvm=e2e-b2b-net --prop memory=600 --prop maxmem=0
qvm-create -q -t e2e-b2b-tpl -l green e2e-b2b-cli --prop netvm=e2e-b2b-fw --prop memory=600 --prop maxmem=0
qvm-ls --raw-data --fields name,template,netvm,ip,ip6 | grep e2e-b2b
