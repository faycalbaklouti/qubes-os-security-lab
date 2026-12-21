# Findings: X44-0080 (`xen/arch/x86/x86_emulate/x86_emulate.h:1-838`)

No leads.

## Why the bug-class pass found nothing
- All 10 inline functions in `xen/arch/x86/x86_emulate/x86_emulate.h` are short, straight-line O(1) helpers (segment predicates, INVPCID `aux` bit packing/unpacking, branchless masked GPR lookup, release-build empty decode-state free stub, and `struct x86_event` setters/reset) with no loops, no locks, no reference counting, no guest memory copies, and no XSM-gated operations.
- Every guest-influenced input reaching these helpers is bounded either inside the helper itself (`is_x86_user_segment` unsigned cast and `<= 5`; `is_x86_system_segment` double-bounded `6..10`; `decode_gpr` compile-time power-of-two check plus unconditional branchless `modrm &= 15` masking both architectural and speculative accesses) or validated immediately before the call (`x86_emulate.c:6285,6288-6307` checking 64-bit `pcid & ~0xfff` and `type <= 3` before `x86emul_invpcid_aux`).
- The three `ASSERT()` checks in `x86_emulate.h` (`176`, `810`, `822`) are backed by runtime preconditions at their callers (`x86_emulate.c:6285` for `pcid`, and `init_context` / immediate `X86EMUL_EXCEPTION` returns / explicit `x86_emul_reset_event` calls for `event_pending`), and `x86_emul_reset_event` zeroes the entire `struct x86_event` so no stale fields persist across squashed or retried events.
- Comparing against `r43` and checking upstream `/srv/qubes-lab/repos/xen` history (`XSA-190` commit `3ab81e01104d`, plus post-r44 refactors `72b05c267e` and `e1060c760d`) showed no unpatched defects or regressions in this header.

## Reachability note correction (`scope.tsv`)
- `scope.tsv` lists `xen/arch/x86/x86_emulate/x86_emulate.h` as `class G` with reachability note `"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"`.
- In Qubes OS defaults (`CONFIG_PV=y`, PV64 Linux stub domains), PV64 stub domains also reach `x86_emulate.h` through `xen/arch/x86/pv/emulate.h` in `pv/emul-priv-op.c` (`is_x86_user_segment`, `x86_emulate_free_state`, `x86_emul_hw_exception`, `x86_emul_pagefault`, `x86_emul_reset_event`, and `x86_emulate` -> `decode_gpr`), `pv/ro-page-fault.c` (`x86_emul_pagefault`, `x86_emulate`), and `pv/emul-inv-op.c` (`x86_emulate`). The `G` class is correct, but the note omits PV64 stub domains.
