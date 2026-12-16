#!/bin/bash
set -eu
B=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-mirage-shared-memory-ring/build47
SMR=f1f4c823d15e6c34c4c5bd04f9bf0282a52384a5
rm -rf $B/fw $B/smr
git clone -q /srv/qubes-lab/repos/qubes-mirage-firewall $B/fw && git -C $B/fw checkout -q 1c582c8
git clone -q $B/smr-pr47.bundle $B/smr && git -C $B/smr checkout -q $SMR
git -C $B/smr rev-parse HEAD HEAD^{tree}
echo "=== Building firewall with shared-memory-ring PR 47 start $(date -u +%FT%TZ) image $(podman image inspect --format '{{.Id}}' localhost/verify-fable-e3-mirage-builder) ==="
timeout 5400 podman run --rm -i --name smr47-build -v $B/fw:/tmp/orb-build -v $B/smr:/tmp/smr:ro localhost/verify-fable-e3-mirage-builder \
  opam exec -- sh -exc 'git config --global --add safe.directory "*"; opam pin add -yn shared-memory-ring.3.2.1 "git+file:///tmp/smr#'$SMR'" && opam pin add -yn shared-memory-ring-lwt.3.2.1 "git+file:///tmp/smr#'$SMR'" && mirage configure -t xen --extra-repos=opam-overlays:https://github.com/dune-universe/opam-overlays.git#632df22c65362cb34fd792f701d7d2a6518cdb60 && make depend && make unikernel'
echo "build rc=$?"
grep -n -A1 'shared-memory-ring' $B/fw/mirage/qubes-firewall-xen.opam.locked | head -12
diff $B/smr/lib/ring.ml $B/fw/duniverse/shared-memory-ring/lib/ring.ml && echo "DUNIVERSE_RING_MATCHES_PR47"
sha256sum $B/fw/dist/qubes-firewall.xen
cp $B/fw/dist/qubes-firewall.xen $B/smr47.xen
echo "=== done $(date -u +%FT%TZ) ==="
