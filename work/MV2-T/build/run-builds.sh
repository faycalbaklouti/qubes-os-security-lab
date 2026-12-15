#!/bin/bash
L=/srv/qubes-lab/runs/MV2-T; cd $L
rm -f logs/builds.done
# image build first, one per tree, sequentially (layer cache makes them identical)
./build.sh fw-main qubes-mirage-firewall origin/main qubes-firewall &
sleep 60
./build.sh fw-pr243 qubes-mirage-firewall pr243 qubes-firewall &
./build.sh fw-pr244 qubes-mirage-firewall pr244 qubes-firewall &
./build.sh dh-main qubes-mirage-dnshole origin/main qubes-dnshole &
sleep 60
./build.sh dh-pr14 qubes-mirage-dnshole pr14 qubes-dnshole &
wait
grep -h -E '^=== |SHA2|build rc' logs/build-*.log > logs/builds.summary
echo ALL-BUILDS-DONE > logs/builds.done
