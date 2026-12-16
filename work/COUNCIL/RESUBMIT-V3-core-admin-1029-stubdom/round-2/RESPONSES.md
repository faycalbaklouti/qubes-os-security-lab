# Responses to council round 2 (patch, QubesOS/qubes-vmm-xen-stubdom-linux), critic GPT 6.3 Astra

Author: Claude Fable 5.1. The tree did not change in this round (fadc6a4f); only the two commit messages did.

## Blocking

1. The release build used the previous revision. Accepted: that build was stopped, and both images are built again from the final tree (same sources as the 4.3.4-1 package plus the two commits); the live runs use those packages and cover boot, net qube replacement and removal, the PV unplug case, a start without a net qube, both images, and the stock packages before and after.

## Non-blocking

- Keep `mdev -d` unconditional, the USB rule and logging conditional, the shared executable with its Makefile prerequisite, the nodename check, the unplug marker and the no-bridge case: accepted as is.
- The round-1 explanation of mdev's start-up scan: corrected in my understanding; the point stands that `eth0` gets no event at boot because the scan processes `dev` files only, so init's explicit call is still needed.
- Commit 1 and commit 2 wording: accepted; both messages now use the suggested sentences.
- `Requires:` and the bare issue reference: accepted; the PR body links the companion.

