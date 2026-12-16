# PLAN: rust-vmm/rust-vmm#221 (issue-edit, [bug:mid])

## Problem
In vm-memory's lazy Xen grant mode (`MmapXenFlags::GRANT | NO_ADVANCE_MAP`, pages mapped only on access), several accesses use the unmapped placeholder pointer: slice, array, overlapping and atomic accesses crash the process with `SIGSEGV`, `get_slice` does pointer arithmetic on null (undefined behaviour under Miri), `VolatileArrayRef` maps `nelem` bytes instead of `nelem * size_of::<T>()`, and `get_host_address` returns the placeholder as `Ok`. A vhost-user backend that maps guest memory this way can crash on ordinary guest requests.

## Thread state
No comments, no maintainer word, nothing quoted. No upstream PR: we contribute anonymously and can't add the DCO `Signed-off-by` rust-vmm requires, so the patch is linked for a maintainer to take over. The same fixes are in our draft PR on the Qubes fork, QubesOS/rust-vmm#1, which was run live against real grant pages between two Xen 4.19.6 domains.

## What is wrong in the current body
About 2,000 lines: six folds of complete cargo output, most of it unrelated warnings. Two claims lack before-fix evidence on any proof page: the zero-length `mmap(..., 0)` case (the live run gives the same result before and after, and there is no failing unit-test log) and the "memmove overlap detection" mechanism (only the crash is observed). Short-sha links.

## Options
A. Keep the five-item list, cut each fold to its decisive lines. Still six folds.
B. Short report in the repository's style: lead with what a backend user sees, the defects as a short list limited to what the evidence shows (four items; zero-length dropped, overlap stated as the observed crash), one cause permalink (`get_slice` in `mmap/xen.rs` at `e2a837d`), the patch link with one plain sentence on why there is no PR, a pointer to QubesOS/rust-vmm#1 for the live run, and one fold with the decisive lines: the live before/after case lines and the three failing mocked-test lines (Miri UB, `SIGSEGV`, length assertion). Proof links to both tracker pages.
C. Open an upstream PR instead. Not possible without a DCO sign-off; no.

## Maintainers' preference (evidence)
Bug reports maintainers answered here are short and technical: #238 (ByteValued padding: two sentences and the struct), #237 (licensing, one paragraph), #133 (virtio-queue verification, a paragraph with references). No folds, no logs pages long. So B.

## Decision (to confirm after round 1)
B. Title: current one lists code defects ("null-pointer arithmetic, OOB array mapping length, and unguarded slice/atomic accesses"). rust-vmm titles here use a crate prefix and a technical statement (#238, #133), so keep the `vm-memory:` prefix and the tag, and shorten to the symptom: "vm-memory: lazy Xen grant mappings crash or return placeholder addresses on access [bug:mid]". Proof: tracker `proofs/QubesOS__rust-vmm__1/README.md` (live) plus `proofs/rust-vmm__rust-vmm__issue-221/README.md` (mocked logs).

## Decision after round 1
B, revised as in round-1/RESPONSES.md (/srv/lanes/council/RESUBMIT-V3-ISSUES-other-3-rust-vmm-221/round-1/RESPONSES.md).
Precedent, not a stated rule: https://github.com/rust-vmm/rust-vmm/issues/238, https://github.com/rust-vmm/rust-vmm/issues/133 (short technical reports with a crate prefix in the title).
