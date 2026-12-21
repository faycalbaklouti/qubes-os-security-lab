# Class Changes — Chunk X43-0100

Original chunk class: `BOOT` (`xen/arch/x86/alternative.c:1-557`, tree `r43`, 10 functions).

## Functions moved

### `place_ret` (`xen/arch/x86/alternative.c:151-181`): `BOOT` -> `G`

`place_ret()` is compiled into runtime `.text` (not `__init` or `init_or_livepatch`) and is called at runtime whenever Xen constructs a per-CPU emulation stub for a guest instruction under Qubes OS 4.3 defaults:

1. **HVM and PVH guests (AppVMs, HVM qubes, driver domains):**
   - VM exit / EPT violation / MMIO / descriptor-table / `#UD` / realmode emulation -> `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1784,2026`), `hvm_ud_intercept()` (`hvm/hvm.c:3868,3911`), or `handle_mmio()` (`xen/arch/x86/include/asm/hvm/emulate.h:90,92`) -> `hvm_emulate_one_insn()` (`xen/arch/x86/hvm/io.c:54,61`) / `hvm_emulate_one()` (`hvm/emulate.c:2865,2869`) / `hvm_emulate_one_mmio()` (`hvm/emulate.c:2872,2905`) -> `_hvm_emulate_one()` (`hvm/emulate.c:2768,2796`) -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1253`) -> 32 direct `place_ret()` call sites (`x86_emulate.c:1399..8265`) plus 4 macro call sites in `x86emul_fpu()` (`xen/arch/x86/x86_emulate/fpu.c:39,49,59,70` via `x86_emulate.c:2068`).

2. **PV64 guests (PV stub domains and PV driver domains):**
   - Guest write `#PF` on read-only page-table or MMIO page -> `pv_ro_page_fault()` (`xen/arch/x86/pv/ro-page-fault.c:342,369,371`) -> `ptwr_do_page_fault()` (`ro-page-fault.c:267,286`) or `mmio_ro_do_page_fault()` (`ro-page-fault.c:316,335,339`) -> `x86_emulate()` -> `place_ret()`.
   - Guest `#GP` on privileged instructions -> `do_general_protection()` (`xen/arch/x86/traps.c:1261,1315`) -> `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1333,1366`) -> `x86_emulate()` -> `place_ret()`.
   - Guest `#GP` on `IN`/`OUT` instructions for a PV domain with I/O port access (`admin_io_okay()` via `ioports_access_permitted()`, e.g., a PV driver domain with PCI I/O BARs) -> `pv_emulate_privileged_op()` -> `read_io()` / `write_io()` (`pv/emul-priv-op.c:377,484`) -> `io_emul_stub_setup()` (`pv/emul-priv-op.c:47,129`) -> `place_ret()`.

Because a guest chooses which instruction is emulated (indirectly choosing the stub write offset passed as `ptr` to `place_ret()`), `place_ret()` is `G`-class and was audited against bug-class checklist items a–l (`CHECKLIST.md`, verdict `clean`). This also makes `xen/arch/x86/alternative.c` a `G`-class file under `scope.tsv` rules.

## Functions unchanged

- `arch_init_ideal_nops`, `add_nops`, `text_poke`, `_apply_alternatives`, `nmi_apply_alternatives`, `_alternative_instructions`, `alternative_instructions`, `alternative_branches`: remain `BOOT` (`__init` or `init_or_livepatch` expanding to `__init` because `# CONFIG_LIVEPATCH is not set` in Qubes `r43` `xen/.config`; called only from `__start_xen()` at `xen/arch/x86/setup.c:1939,1966` on the BSP before AP bringup).
- `apply_alternatives`: `not-built` (`# CONFIG_LIVEPATCH is not set`; even with livepatching enabled, only dom0 reaches it via `XEN_SYSCTL_livepatch_op` -> `xen/common/livepatch.c:905`).
