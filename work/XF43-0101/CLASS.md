# Class Review - Chunk X43-0101

Chunk: `X43-0101` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`, initial class `BOOT`, `xen/arch/x86/boot/head.S:1-888`, 9 functions, all `built=yes`).

Summary: **1 function moved to another class (`BOOT` -> `D0`)**; **0 functions moved to `G`**. The remaining 8 functions stay `BOOT`.

## Functions Moved to Another Class

### `__high_start` (`BOOT` -> `D0`)

- Chunk entry: `xen/arch/x86/boot/head.S:48-870` (actual definition is in `#include "x86_64.S"` at `head.S:888`, `xen/arch/x86/boot/x86_64.S:4-83`, placed in the permanent `.text` section rather than `.init.text`).
- Why it moves from `BOOT` to `D0`:
  Unlike the other 8 functions in `head.S`, `__high_start` stays mapped after `init_done()` and executes post-boot whenever dom0 brings secondary CPUs online. Every post-boot path enters via `start64` (`xen/arch/x86/boot/trampoline.S:116`: `movabs $__high_start, %rdi; jmpq *%rdi`) <- `trampoline_protmode_entry` <- `trampoline_realmode_entry` (SIPI target programmed by `do_boot_cpu()`, `xen/arch/x86/smpboot.c:578`) <- `__cpu_up()` <- `cpu_up()` (`xen/common/cpu.c:150`):
  1. ACPI S3 resume: `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:459`) -> `acpi_enter_sleep()` -> `enter_state()` -> `enable_nonboot_cpus()` (`xen/arch/x86/acpi/power.c:327`) -> `cpu_up()`.
  2. CPU online and hotadd: `do_platform_op(XENPF_cpu_online | XENPF_cpu_hotadd)` (`xen/arch/x86/platform_hypercall.c:668,717`) -> `cpu_up_helper()` / `cpu_add()` -> `cpu_up()`.
  3. Core parking unpark (`CONFIG_CORE_PARKING=y`): `do_platform_op(XENPF_core_parking)` (`xen/arch/x86/platform_hypercall.c:729`) -> `core_parking_helper()` (`xen/common/core_parking.c:200`) -> `cpu_up()`.
  4. Sysctl CPU hotplug / SMT enable: `do_sysctl(XEN_SYSCTL_cpu_hotplug)` (`xen/common/sysctl.c:477`) -> `arch_do_sysctl()` (`xen/arch/x86/sysctl.c:67,126`) -> `cpu_up_helper()` / `smt_up_down_helper()` -> `cpu_up()`.
- Why it is not `G`:
  - `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:230`) before dispatching any sub-op.
  - `do_sysctl()` enforces `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`) before calling `arch_do_sysctl()`.
  - Under Qubes OS defaults (`# CONFIG_XSM is not set`), both hooks resolve to `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:85-104`, `:175`, `:611`), which allows only `is_control_domain(src)` (dom0) and returns `-EPERM` for every HVM/PVH qube, PV64 stub domain, and driver domain.
  - The PV shim call to `cpu_up_helper()` (`xen/arch/x86/pv/shim.c:859`) is not compiled because `CONFIG_XEN_GUEST` is not set in Qubes `xen/.config`.
  - No untrusted guest data reaches `__high_start`: it reads only `boot_gdtr` (`.rodata`, `xen/arch/x86/desc.c:95`), `stack_start` (set by `setup.c:158` or `smpboot.c:588`), `multiboot_ptr` (BSP boot only), and `xen_msr_s_cet_value()` (from `boot_cpu_data`).

## Functions Remaining BOOT (8 functions)

1. `early_error` (`head.S:48-214`, label at `:146`), `__efi64_mb2_start` (`:229-366`, label at `:221`), `x86_32_switch` (`:369-384`, label at `:368`), `cs32_switch` (`:390-407`, label at `:388`), `__start` (`:463-544`, label at `:462`), `trampoline_bios_setup` (`:552-593`, label at `:546`), and `trampoline_setup` (`:601-870`, label at `:595`):
   - All 7 functions reside in `.init.text` (`meta/r43/build/asm-functions.tsv`).
   - They run strictly on the BSP during early Multiboot1/Multiboot2/UEFI-MB2 boot before `__start_xen()` completes. (`__pvh_start` at `head.S:409-460` is guarded by `#ifdef CONFIG_PVH_GUEST`, which is unset in Qubes `xen/.config`.)
   - `init_done()` (`xen/arch/x86/setup.c:756-771`) zeros `[__init_begin, __init_end)` and destroys their mappings (`destroy_xen_mappings()` + `init_xenheap_pages()`) right after unpausing dom0, before any guest exists.
2. `start` (`head.S:48-870`, `ENTRY(start)` at `:47`, section `.text.header`):
   - Single `jmp __start` instruction referenced only as the ELF entry `start_pa` (`xen/arch/x86/xen.lds.S:25,74`) and in the Multiboot2 `RELOCATABLE` header tag (`head.S:88`).
   - No runtime caller exists in Xen, dom0, or any guest (and its target `__start` is unmapped after `init_done()`).
   - Note: `xenidx.py callers r43:start` reports `xen/arch/x86/oprofile/nmi_int.c:270`, which is a struct member call `model->start(msrs)`, unrelated to `head.S:start`.
