#!/bin/bash
set -euo pipefail
W=/srv/e2e/EXP-U72/fuzzwork
sudo podman rm -f exp-u72-base-tmp >/dev/null 2>&1 || true
sudo podman run --name exp-u72-base-tmp --network=host registry.fedoraproject.org/fedora:41 \
    bash -c 'dnf5 -y -q install python3-rpm rpm-build >/dev/null 2>&1; rpm -q rpm rpm-libs rpm-sequoia python3-rpm'
sudo podman commit -q exp-u72-base-tmp localhost/exp-u72-fuzz-base:1
sudo podman rm -f exp-u72-base-tmp >/dev/null
sudo podman rm -f exp-u72-fuzz >/dev/null 2>&1 || true
sudo podman run -d --name exp-u72-fuzz --cpus 10 --network=host -v "$W":/fuzz localhost/exp-u72-fuzz-base:1 sleep infinity
sudo podman exec exp-u72-fuzz bash -c 'ldd /fuzz/build-src/fuzz/target/x86_64-unknown-linux-gnu/release/canon_splice | grep -E "rpm|not found"'
sudo podman exec exp-u72-fuzz bash -c 'mv /fuzz/logs/campaign.info /fuzz/logs/campaign1.info; for t in canon_splice canon_full sigpkt; do mv /fuzz/logs/$t.log /fuzz/logs/$t.run1.log; done'
sudo podman exec -d exp-u72-fuzz bash -c 'DURATION=7000 bash /fuzz/cfg/run_campaign.sh'
sleep 45
cat "$W"/logs/campaign.info
for t in canon_splice canon_full sigpkt; do grep -a -E '#[0-9]+' "$W/logs/$t.log" | tail -1 | cut -c1-150; done
