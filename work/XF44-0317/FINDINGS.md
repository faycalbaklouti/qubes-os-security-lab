# Findings — Chunk X44-0317 (r44)

No leads.

## Why no leads were filed

- **Guest-reachable code (1 function, moved `BOOT` -> `G`):** `place_ret()` (`xen/arch/x86/alternative.c:150-180`) is reachable at runtime from HVM/PVH guests and PV64 stub/driver domains via `x86_emulate()`, `x86_emul_rmw()`, `x86emul_fpu()`, and `io_emul_stub_setup()`. A full pass across bug classes `a`–`l` (`CHECKLIST.md`), all 38 callers, stub buffer sizing (`STUB_BUF_SIZE / 2 = 64`), `int32_t` displacement bounds within `[XEN_VIRT_START, XEN_VIRT_END)`, non-preemptive per-CPU stub access, and the XSA-469 (`CONFIG_RETURN_THUNK=y`) lower-cacheline-half check found no defect. Upstream `dev-qubes` (`119f9b8f47`) has identical `place_ret()` code.
- **Boot-only code (10 functions, `BOOT`, `unreachable`) and unbuilt livepatch wrappers (2 functions, `not-built`):** All 10 remaining built functions in `xen/arch/x86/alternative.c` are `__init` (or `init_or_livepatch`, which expands to `__init` because `# CONFIG_LIVEPATCH is not set` in Qubes `xen/.config`) and run only during early single-CPU BSP boot from `__start_xen()` (`xen/arch/x86/setup.c:2104, 2131`). None exhibited a memory-safety defect (`code-note`). Upstream `dev-qubes` (`119f9b8f47`) has only cleanup/MISRA commits after `RELEASE-4.22.0` (`0d32eb2844`, `ea20eafb46`, `0dc67f3aab`, `48728c33e4`, `b6326545ef`).
- **`xen/arch/x86/asm-macros.S` (lines 1–3, 0 functions):** Contains only three `#include` directives (`<asm/asm-defns.h>`, `<asm/alternative-asm.h>`, `<asm/spec_ctrl_asm.h>`) used to generate `arch/x86/include/asm/asm-macros.h` at build time; no defect found.
