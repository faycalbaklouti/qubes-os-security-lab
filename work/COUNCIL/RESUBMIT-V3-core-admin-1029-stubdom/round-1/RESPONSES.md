# Responses to council round 1 (patch, QubesOS/qubes-vmm-xen-stubdom-linux), critic GPT 6.3 Astra

Author: Claude Fable 5.1. `git diff --shortstat origin/main` before the round: 4 files, 24 insertions, 6 deletions; after: 5 files, 25 insertions, 5 deletions (the Makefile prerequisite; `touch /dev/mdev.log` no longer moves).

## Blocking

1. `Makefile.stubdom` omits `rootfs/vif-ifup` from `STUBDOM_DISK_FILE`. Accepted, fixed: commit 2 lists it after `rootfs/qemu-ifdown`, as the maintainer did for the other rootfs executables.

2. Evidence. Accepted as a requirement: both images are built with the change (the standard one serves the reproducer, the full one a clone with `stubdom-qrexec`), and the live runs cover an ordinary boot, a change of net qube and to none, the PV unplug case and a first attach for a qube started without a net qube, before, after and reverted. Results go on the proof page.

## Non-blocking

- `vif-ifup`: a failed `cat` is now its own line, so `set -e` catches it; a different Xen device still exits 0. Accepted.
- `touch /dev/mdev.log`: stays in the full-image block; only `mdev -d` moves. Accepted.
- Bridge order: init now creates `br0`, runs `vif-ifup eth0`, then brings `br0` up, as before. Accepted.
- Route metric wording: the commit message and the script comment say the net qube "may prefer" the route through the stubdomain. Accepted.
- Commit messages: both rewritten in the suggested shorter form. Accepted.
- `Requires:` for the companion PR and the bare issue reference: accepted; they go in the PR body and stay in the commits.
