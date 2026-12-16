# Responses to council RESUBMIT-V3-core-admin-1029-xen-v2 round 2 (patch), critic GPT 6.3 Astra

Author: Claude Fable 5.1. RESULT: clean (no blocking point). The tree did not change after this round: xen commit ba63540f (tree c39ad2f9), qubes-vmm-xen commit 1edb9583 (tree 4d1002d3); the packages under live test were built from this patch file (sha256 1f988f5b...).

## Non-blocking

- Reuse `guest_aodev` for the guest rollback instead of `undo_aodev`: rejected. Reusing it is permitted, but the three embedded operations (guest add, stubdomain add or removal, guest rollback) then stay readable as three states, and the extra `libxl__ao_device` lives in the gc-allocated state for the duration of one hotplug; the shape round decides whether it must go.
- Shared conversion, attachment order, replacement and removal, rollback ownership, scope, packaging: accepted as is.
- Record the five inner shape warnings: the size reflects the paired asynchronous operations, the replacement and the rollback; the repeated dispatches, force initializers and completion calls serve distinct paths (this sentence goes into SUMMARY.md).
- Xen commit first sentence reordering: rejected; the current sentence passes the checker with zero warnings and keeps the main clause first (S1).
- Testing: accepted; the integration test stays a qubes-core-admin follow-up, and the live proof is reported on the proof page.
