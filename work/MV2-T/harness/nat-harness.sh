#!/bin/bash
set -e
L=/srv/qubes-lab/runs/MV2-T; H=$L/build/nat-harness
rm -rf $H; mkdir -p $H/nattest
cp -a $L/build/fw-main/duniverse $H/
printf '(lang dune 3.0)\n' > $H/dune-project
printf '(vendored_dirs duniverse)\n' > $H/dune
cp $L/nat-t.ml $H/nattest/t.ml; cp $L/nat-dune $H/nattest/dune
exec > $L/logs/nat-harness.log 2>&1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "firewall tree: main $(git -C $L/src/qubes-mirage-firewall rev-parse origin/main); mirage-nat: $(grep '^version' $H/duniverse/mirage-nat/mirage-nat.opam)"
echo "--- My_nat.free_udp_port on main (my_nat.ml):"
git -C $L/src/qubes-mirage-firewall show origin/main:my_nat.ml | grep -n 'Nat.is_port_free'
echo "--- harness source:"; cat $H/nattest/t.ml
echo "--- build and run (podman image mv2t-fw-main, same OCaml switch as the unikernel build)"
podman run --rm -v $H:/tmp/orb-build:Z mv2t-fw-main sh -c 'opam exec -- dune build --root . ./nattest/t.exe 2>&1 | tail -40; ./_build/default/nattest/t.exe'
echo "harness rc=$?"
