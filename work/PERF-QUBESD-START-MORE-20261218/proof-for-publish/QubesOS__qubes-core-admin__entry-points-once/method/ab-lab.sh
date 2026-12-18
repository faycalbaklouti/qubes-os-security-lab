#!/bin/bash
# Interleaved A/B of qubesd restarts in the R4.4 lab dom0 (as root): each arm's qubes-core-dom0 RPM installed in
# turn, then 1 warm-up and 10 timed restarts until the Admin API answers (restart2.py, 3 s pause), for 5 rounds with
# the order of the arms rotated each round (50 timed restarts per arm); functional checks once per arm (checks.sh);
# the original package is restored at the end.
# usage: systemd-run --unit pqm-ab-<set> bash /root/pqm/ab-lab.sh <set> <arm>=<rpm>...
set -u
D=/root/pqm
SET=$1
shift
ARMS=("$@")
N=${#ARMS[@]}
O=$D/results/ab-$SET
ORIG=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
mkdir -p "$O"
exec 9> "$D/session.lock"
flock -n 9 || { echo "another session holds $D/session.lock" > "$O/ab.log"; exit 1; }
exec > "$O/ab.log" 2>&1
wait_qubesd() { for i in $(seq 240); do qvm-ls --raw-list > /dev/null 2>&1 && return 0; sleep 0.5; done; return 1; }
install() { rpm -Uvh --oldpackage --replacepkgs "$1" > /dev/null 2>&1 || { echo "install $1 failed"; exit 1; }; systemctl restart qubesd; wait_qubesd; }
echo "== ab $SET start $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run)"
for a in "${ARMS[@]}"; do echo "${a%%=*} $(sha256sum "${a#*=}")"; done
for r in 1 2 3 4 5; do
    for k in $(seq 0 $((N - 1))); do
        a=${ARMS[$(( (k + r - 1) % N ))]}
        install "${a#*=}"
        echo "round $r arm ${a%%=*} $(rpm -q qubes-core-dom0) load $(cat /proc/loadavg) domains $(xl list | tail -n +2 | wc -l) qubes $(qvm-ls --raw-list | wc -l) $(date -u +%T)"
        python3 "$D/restart2.py" --label "$SET-${a%%=*}-r$r" --out "$O" --warmup 1 --runs 10 --pause 3 | sed 's/^/    /'
    done
done
for a in "${ARMS[@]}"; do
    install "${a#*=}"
    bash "$D/checks.sh" "$O/checks-${a%%=*}"
done
install "$ORIG"
echo "restored $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')"
echo "== ab $SET end $(date -u +%FT%TZ)"
touch "$O/done"
