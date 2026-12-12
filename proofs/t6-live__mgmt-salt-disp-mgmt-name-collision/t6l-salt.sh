#!/bin/bash
# T6-live item 3: qubesctl disp-mgmt name truncation collision (bare-metal host 2)
D=/root/e2e/T6-live
A=e2e-t6l-workstation18
B=e2e-t6l-workstation18-dvm
mkdir -p /srv/salt/e2e-t6l
cat > /srv/salt/e2e-t6l/marker.sls <<'SLS'
t6l-marker:
  file.managed:
    - name: /root/t6l-marker
    - contents: |
        grains_id={{ grains['id'] }}
        pillar_type={{ salt['pillar.get']('qubes:type', 'NONE') }}
        pillar_template={{ salt['pillar.get']('qubes:template', 'NONE') }}
SLS
run() {  # $1 label, rest = qubesctl args
  local lab=$1; shift
  echo "=== $lab $(date -u +%FT%TZ) ==="
  for v in $A $B; do qvm-run -q -u root $v 'rm -f /root/t6l-marker' ; done
  : > /var/log/qubes/mgmt-$A.log; : > /var/log/qubes/mgmt-$B.log
  ( while sleep 1; do qvm-ls --raw-data --fields NAME,STATE 2>/dev/null | grep '^disp-mgmt-e2e' | sed "s/^/[$(date -u +%T)] /"; done ) > $D/$lab.disp-watch.txt 2>&1 &
  W=$!
  echo "\$ qubesctl $*"
  timeout 900 qubesctl "$@"; echo "qubesctl rc=$?"
  kill $W
  echo "--- disp-mgmt qubes seen (unique lines):"; sort -u -k2 $D/$lab.disp-watch.txt | awk '{print $2}' | sort | uniq -c
  for v in $A $B; do echo "--- marker in $v:"; qvm-run -p -u root $v 'cat /root/t6l-marker 2>&1'; done
  for v in $A $B; do echo "--- /var/log/qubes/mgmt-$v.log:"; cut -c1-220 /var/log/qubes/mgmt-$v.log | grep -v '^ *$' | tail -40; done
  echo "--- leftover disp-mgmt:"; qvm-ls --raw-data --fields NAME,STATE | grep '^disp-mgmt-' || echo none
  echo "--- policy file:"; cat /run/qubes/policy.d/30-qubesctl-salt.policy 2>&1
}
{
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-mgmt-salt qubes-mgmt-salt-dom0 qubes-core-dom0 qubes-core-admin-client
qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,MANAGEMENT_DISPVM 2>/dev/null | grep e2e-t6l
qvm-start --skip-if-running $A; qvm-start --skip-if-running $B
run control-A-alone --skip-dom0 --targets=$A --show-output state.sls e2e-t6l.marker
run control-B-alone --skip-dom0 --targets=$B --show-output state.sls e2e-t6l.marker
for i in 1 2 3; do
run both-$i --skip-dom0 --targets=$A,$B --show-output state.sls e2e-t6l.marker
done
run both-maxconc1 --skip-dom0 --max-concurrency 1 --targets=$A,$B --show-output state.sls e2e-t6l.marker
} 2>&1
