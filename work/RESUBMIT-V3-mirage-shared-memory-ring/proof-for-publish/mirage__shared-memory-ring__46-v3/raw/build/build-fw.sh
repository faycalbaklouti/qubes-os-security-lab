#!/bin/bash
set -eu
B=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-mirage-shared-memory-ring/build
rm -rf $B/fw $B/smr
echo "host=$(hostname -s) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
git clone -q /srv/qubes-lab/repos/qubes-mirage-firewall $B/fw && git -C $B/fw checkout -q 1c582c8
git clone -q -b r4 $B/smr-r5.bundle $B/smr
git -C $B/smr rev-parse HEAD HEAD^{tree}
echo "=== Building smr46-r5 start $(date -u +%FT%TZ) image $(podman image inspect --format '{{.Id}}' localhost/verify-fable-e3-mirage-builder) ==="
timeout 5400 podman run --rm -i --name smr46-r5-build -v $B/fw:/tmp/orb-build -v $B/smr:/tmp/smr:ro localhost/verify-fable-e3-mirage-builder \
  opam exec -- sh -exc 'git config --global --add safe.directory "*"; opam pin add -yn shared-memory-ring.3.2.1 "git+file:///tmp/smr#d3dfeaf00ffaa65daa27a633a674c002a3a4c79c" && opam pin add -yn shared-memory-ring-lwt.3.2.1 "git+file:///tmp/smr#d3dfeaf00ffaa65daa27a633a674c002a3a4c79c" && mirage configure -t xen --extra-repos=opam-overlays:https://github.com/dune-universe/opam-overlays.git#632df22c65362cb34fd792f701d7d2a6518cdb60 && make depend && make unikernel'
echo "build rc=$?"
grep -n -A1 'shared-memory-ring' $B/fw/mirage/qubes-firewall-xen.opam.locked | head -12
diff <(grep -A2 'ring' $B/fw/duniverse/shared-memory-ring/lib/ring.ml | head -0) /dev/null || true
diff $B/smr/lib/ring.ml $B/fw/duniverse/shared-memory-ring/lib/ring.ml && echo "DUNIVERSE_RING_MATCHES_BRANCH"
sha256sum $B/fw/dist/qubes-firewall.xen
cp $B/fw/dist/qubes-firewall.xen $B/smr46-r5.xen
echo "=== done $(date -u +%FT%TZ) ==="
