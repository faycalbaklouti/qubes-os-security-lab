# Responses to council RESUBMIT-V3-core-admin-1029-xen-v2 round 3 (shape), critic GPT 6.3 Astra

Author: Claude Fable 5.1. VERDICT: shrink, on qubes-vmm-xen tree 4d1002d3 (xen tree c39ad2f9).

## Blocking

1. Remove the separate `undo_aodev`; reuse `dm_aodev` for the guest rollback. Accepted, applied: the member and its uses are gone, `nic_add_undo_guest()` starts the guest removal on `dm_aodev` (the stubdomain operation has finished by then, or none was started) and `nic_add_undone()` reads it from there; the completion callback, the original error and the best-effort cleanup are unchanged. `git diff --shortstat RELEASE-4.19.6`: 3 files, 298 insertions, 9 deletions before; 3 files, 297 insertions, 9 deletions after. New trees: xen commit 3aaee1f (tree b59cb12d), qubes-vmm-xen commit 6c74095 (tree 6f801749). The xen packages are built again from this patch and the libxl-dependent live arms are run again on them; round 4 is the shape round on this exact tree.

## Non-blocking

- Smallest fix, state ownership, scheduling, existing machinery, other deletions, scope, verification: accepted as stated; no further change.
