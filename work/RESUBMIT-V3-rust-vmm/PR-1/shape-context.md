# Context for the shape round (round 3) of RESUBMIT-V3-rust-vmm-PR-1

The target is fixed by the orchestrator's task: rework the existing open draft PR QubesOS/rust-vmm#1 on branch `os-handle`. Where the series should be routed (fork or upstream rust-vmm) and the DCO sign-off are already recorded for the judge in DECISION.md (rounds 1 and 2, RESPONSES point 1). They are not code-shape questions. Please judge only the five shape questions on this exact tree.

Tree under review: `git rev-parse HEAD^{tree}` = 39d6c238565bd47029e57145c600ebc5c8ff3639, head commit f013c2af82887de06a3db98d05fc6e1396cf3165, base `origin/os-handle` f811a5d0.

Evidence already run on this tree:
- unit-arms.log: every new test fails on the base plus the tests commit, passes on the branch, and fails again when its own fix commit is reverted. Fix 1 (wrapping pointer arithmetic) has no unit-level observable. The plain two-guard copy without the same-region buffer branch corrupts the 16 KiB overlap test.
- live-run.log: on bare-metal Qubes OS 4.3.2 (Xen 4.19.6), dom0 maps 16 grant pages a real guest exported with gntalloc. Stock os-handle and the branch with the six fixes reverted crash with SIGSEGV on copy_to_volatile_slice, atomic store/load, get_atomic_ref, a page-crossing u64 array and the overlapping copy, and panic (EINVAL) on an empty page-aligned slice. The branch completes all of them, and guest memory shows the written bytes.
- Round 2 points 3 and 4 were fixed (subslice to `count` in the buffered path, and a sentinel in the array test).
