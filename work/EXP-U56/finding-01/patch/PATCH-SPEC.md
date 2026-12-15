# PATCH-SPEC: finding-01 (for a Fable 5.2 writer; internal, held private)

Not for mailing or for any public branch. Xen asks for bug reports without patches from us (Stefano Stabellini, xen-devel, 15 Dec), and Xen's `AGENTS.md` (staging) asks that a possible security issue stays private until the security team decides. Its section 5.4 allows a proposed fix as a patch in the private report; whether to send one is the user's and the judge's decision. The spec says what a fix has to do, so a writer can produce it if asked.

| Item | Value |
|---|---|
| Tree | `xen.git` `staging` (e1b61f9f54f7 or later; line 2552); same code in RELEASE-4.22.0 and 4.22.1 (line 2578), stable-4.22 (2578) and stable-4.21 (2576, backport 6ad825078ee9) |
| File and function | `xen/arch/x86/traps.c`, `handle_eretu_event()` |
| Owner of the state | `handle_eretu_event()`: it builds the guest frame that `entry_FRED_R3` redelivers, and the event data is part of that frame |
| Change | make the event-data copy go from the fault frame to the guest frame, like the four assignments after it: destination `cpu_regs_fred_info(gregs)`, source `cpu_regs_fred_info(regs)` |
| Lines changed | one |
| Nothing else | no new helper, no change to the IDT path, `entry_from_pv()` or `__context_switch()`: `entry_from_pv()` is reached only from `entry_FRED_R3`, after a ring-3 hardware event (which writes the slot) or after this redirect |
| Fixes line | `Fixes: 99edc6c2a0f5 ("x86/pv: ERETU error handling")` |
| Test, observed | on an emulated FRED CPU (Bochs): XTF `pv-ldt-return` and `pv-ldt-return-2vcpu` (`../poc/`) FAILURE on stock 4.22.0, SUCCESS with the line swapped (`../arms/fixed-test-only.diff`, a test-only change by Claude Opus 5.5), FAILURE with the swap reverted; SUCCESS on all arms with `fred=0`. Not run on real FRED hardware |
