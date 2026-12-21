# Class Changes — Chunk X44-0317 (r44)

Original chunk class: `BOOT` (`xen/arch/x86/alternative.c:1-597`; `xen/arch/x86/asm-macros.S:1-3`, 13 functions).

## Functions moved to another class (1)

### `place_ret` (`xen/arch/x86/alternative.c:150-180`): `BOOT` -> `G`

`place_ret()` is compiled into regular runtime `.text` (neither `__init` nor `init_or_livepatch`) and is invoked at runtime on per-CPU emulation stubs whenever Xen emulates guest instructions under Qubes OS defaults:

1. **HVM and PVH guests (AppVMs, sys-net, sys-usb):**
   - VM exit / EPT violation / MMIO / I/O emulation -> `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2759`) -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1256`) -> 31 direct `place_ret()` call sites (lines 1403..8179) plus 4 macro call sites in `x86emul_fpu()` (`xen/arch/x86/x86_emulate/fpu.c:39, 49, 59, 70`).
   - HVM read-modify-write emulation -> `hvmemul_rmw()` (`xen/arch/x86/hvm/emulate.c:1557, 1568`) -> `x86_emul_rmw()` (`xen/arch/x86/x86_emulate/x86_emulate.c:8503`) -> `place_ret()`.
2. **PV64 stub domains and PV driver domains:**
   - Guest write `#PF` on read-only page-table or MMIO page -> `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:415`) -> `ptwr_do_page_fault()` (`ro-page-fault.c:287`) or `mmio_ro_do_page_fault()` (`ro-page-fault.c:408, 412`) -> `x86_emulate()` -> `place_ret()`.
   - Guest `#GP` on privileged `IN`/`OUT` instruction when the domain has I/O port access (`admin_io_okay()`, e.g., a PV driver domain with PCI I/O BARs) -> `do_general_protection()` (`xen/arch/x86/traps.c:1461`) -> `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1393`) -> `read_io()`/`write_io()` (`emul-priv-op.c:381, 489`) -> `io_emul_stub_setup()` (`emul-priv-op.c:133`) -> `place_ret()`.

Because a guest controls which instruction is emulated (and thus the stub write offset passed to `place_ret()`), `place_ret()` is `G`-class and was audited with the full bug-class checklist (`CHECKLIST.md`, verdict `clean`). This also makes `xen/arch/x86/alternative.c` a `G`-class file under `scope.tsv` rules.

## Functions remaining in `BOOT` (12)

- **Boot-only `unreachable` (10):** `arch_init_ideal_nops`, `add_nops`, `text_poke`, `seal_endbr64`, `_apply_alternatives`, `apply_alt_calls`, `nmi_apply_alternatives`, `_alternative_instructions`, `alternative_instructions`, `boot_apply_alt_calls`. All are `__init` (or `init_or_livepatch`, which expands to `__init` because `# CONFIG_LIVEPATCH is not set` in Qubes `xen/.config`) and are reached only from `__start_xen()` (`xen/arch/x86/setup.c:2104, 2131`) during early single-CPU BSP boot before APs or guests exist.
- **`not-built` (2):** `apply_alternatives` and `livepatch_apply_alt_calls` (`#ifdef CONFIG_LIVEPATCH`, disabled in Qubes `xen/.config`).

## File note: `xen/arch/x86/asm-macros.S` (0 functions)

`xen/arch/x86/asm-macros.S` (3 lines) defines no functions; it only `#include`s `<asm/asm-defns.h>`, `<asm/alternative-asm.h>`, and `<asm/spec_ctrl_asm.h>` to generate `arch/x86/include/asm/asm-macros.h` at build time (used across both boot and guest-entry C/ASM code, as `scope.tsv` already notes).
