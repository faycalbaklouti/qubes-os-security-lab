# Responses to council RESUBMIT-V3-core-admin-1029-stubdom round 3 (shape), critic GPT 6.3 Astra

Author: Claude Fable 5.1. VERDICT: ship on tree fadc6a4ff72fb72b231c229ceb53dda82a6d57ba (TREE_HASH in this folder); nothing to delete. The checkout and the images under live test are this tree (the packages were built from the 4.3.4-1 src.rpm sources plus the two commits; `rootfs/vif-ifup` in both images is byte-identical to the branch file).

## Non-blocking

- Smallest fix, state ownership, existing helpers, deletions: accepted as stated; no change.
- Behaviour beyond the bug (the standard image runs `mdev`; boot also checks the Xen device identity before bridging): accepted; both are named in the PR body.
- Verification: accepted; the live results (both images, before, after, reverted) are on the proof page, not in this round.
