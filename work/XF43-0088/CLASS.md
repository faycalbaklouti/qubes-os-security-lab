# Class Check: X43-0088

Class changes: 0 (no functions moved to class G).

Chunk `X43-0088` (`xen/arch/x86/cpu/microcode/core.c:1-926`, 29 functions, tree `r43`) was classed `D0` by the setup lane. Every function was traced to all direct and transitive callers under Qubes OS defaults (`CONFIG_XSM` disabled so `xen/include/xsm/dummy.h` applies; `CONFIG_PV32` off; PVH AppVMs, PV64 stub domains, PCI-passthrough driver domains).

## Reachability summary

- 9 functions are `__init` boot-only code (`microcode_set_module`, `parse_ucode`, `microcode_scan_module`, `microcode_grab_module`, `microcode_init`, `early_update_cache`, `microcode_init_cache`, `early_microcode_update_cpu`, `early_microcode_init`), called only from EFI boot (`efi_arch_cfg_file_late`), boot command-line parsing (`custom_param("ucode")`), `__start_xen`, or `__initcall` before any guest runs.
- 15 runtime functions (`microcode_update`, `microcode_update_helper`, `do_microcode_update`, `control_thread_fn`, `primary_thread_fn`, `secondary_thread_fn`, `microcode_nmi_callback`, `primary_thread_work`, `secondary_nmi_work`, `set_state`, `wait_for_state`, `wait_for_condition`, `wait_cpu_callin`, `wait_cpu_callout`, `is_cpu_primary`) are reached solely via `do_platform_op` / `compat_platform_op` case `XENPF_microcode_update` (`xen/arch/x86/platform_hypercall.c:314`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:229` -> `xen/include/xsm/dummy.h:611` -> `is_control_domain(current->domain)`).
- 2 runtime functions (`microcode_update_one`, `microcode_update_cpu`) are called during boot, AP bringup (`start_secondary`, `xen/arch/x86/smpboot.c:374`, driven by boot or dom0 `XSM_PRIV` CPU hotplug/core parking), and S3 resume (`enter_state`, `xen/arch/x86/acpi/power.c:286`, gated by `XENPF_enter_acpi_sleep` / `xsm_platform_op(XSM_PRIV)`).
- 3 helper functions (`parse_blob`, `microcode_update_cache`, `microcode_free_patch`) are called only from the boot cache path or the dom0-only paths above.
- Indirect dom0 data-flow check: `XSM_PRIV` excludes stub domains (`XSM_DM_PRIV`) and driver domains; `XENPF_microcode_update` is invoked only by dom0 (`xen-ucode` / `xc_microcode_update` or dom0 kernel) with host microcode firmware, not guest or xenstore data.

## Per-function verification

| Function | Lines | Setup class | Verified class | Caller path and gate |
|---|---:|---|---|---|
| `microcode_set_module` | 107-111 | D0 | D0 / BOOT-only (unchanged) | `__init`; `efi_arch_cfg_file_late` (`efi-boot.h:308`). |
| `parse_ucode` | 118-152 | D0 | D0 / BOOT-only (unchanged) | `__init`; `custom_param("ucode")` (`core.c:153`). |
| `microcode_scan_module` | 155-205 | D0 | D0 / BOOT-only (unchanged) | `__init`; `microcode_grab_module` (220), `microcode_init_cache` (818) <- `__start_xen`. |
| `microcode_grab_module` | 207-221 | D0 | D0 / BOOT-only (unchanged) | `__init`; `early_microcode_init` (911) <- `__start_xen` (`setup.c:1327`). |
| `parse_blob` | 248-253 | D0 | D0 (unchanged) | `early_update_cache` (788) or `microcode_update_helper` (610) <- `xsm_platform_op(XSM_PRIV)`. |
| `microcode_free_patch` | 255-258 | D0 | D0 (unchanged) | `microcode_update_cache`, `microcode_update_cpu`, `microcode_update_helper` (boot/AP/S3/dom0). |
| `microcode_update_cache` | 261-280 | D0 | D0 (unchanged) | `early_update_cache` (800) or `microcode_update_helper` (684) <- `xsm_platform_op(XSM_PRIV)`. |
| `is_cpu_primary` | 283-294 | D0 | D0 (unchanged) | `microcode_nmi_callback` (404), `do_microcode_update` (568), `microcode_update_helper` (662). |
| `wait_for_condition` | 297-312 | D0 | D0 (unchanged) | `control_thread_fn` (497, 529) <- `XENPF_microcode_update`. |
| `wait_cpu_callin` | 314-317 | D0 | D0 (unchanged) | Callback in `control_thread_fn` (497) <- `XENPF_microcode_update`. |
| `wait_cpu_callout` | 319-322 | D0 | D0 (unchanged) | Callback in `control_thread_fn` (529) <- `XENPF_microcode_update`. |
| `microcode_update_cpu` | 330-354 | D0 | D0 (unchanged) | `early_microcode_update_cpu` (861) or `microcode_update_one` (777) (boot/AP/dom0 S3). |
| `wait_for_state` | 356-368 | D0 | D0 (unchanged) | Late-load thread/NMI helpers <- `XENPF_microcode_update`. |
| `set_state` | 370-373 | D0 | D0 (unchanged) | `control_thread_fn` (492, 516, 545) <- `XENPF_microcode_update`. |
| `secondary_nmi_work` | 375-382 | D0 | D0 (unchanged) | `microcode_nmi_callback` (423) <- `control_thread_fn`. |
| `primary_thread_work` | 384-399 | D0 | D0 (unchanged) | `microcode_nmi_callback` (421), `primary_thread_fn` (471) <- `XENPF_microcode_update`. |
| `microcode_nmi_callback` | 401-427 | D0 | D0 (unchanged) | Installed only by `control_thread_fn` (489) during dom0 `stop_machine_run`. |
| `secondary_thread_fn` | 429-449 | D0 | D0 (unchanged) | `do_microcode_update` (571) <- `microcode_update_helper`. |
| `primary_thread_fn` | 451-472 | D0 | D0 (unchanged) | `do_microcode_update` (569) <- `microcode_update_helper`. |
| `control_thread_fn` | 474-554 | D0 | D0 (unchanged) | `do_microcode_update` (567) <- `microcode_update_helper`. |
| `do_microcode_update` | 556-574 | D0 | D0 (unchanged) | `stop_machine_run` in `microcode_update_helper` (678). |
| `microcode_update_helper` | 581-713 | D0 | D0 (unchanged) | `continue_hypercall_on_cpu(0, ...)` in `microcode_update` (743). |
| `microcode_update` | 715-744 | D0 | D0 (unchanged) | `do_platform_op` / `compat_platform_op` (`platform_hypercall.c:314`) behind `xsm_platform_op(XSM_PRIV)`. |
| `microcode_init` | 746-765 | D0 | D0 / BOOT-only (unchanged) | `__initcall(microcode_init)` (`core.c:766`). |
| `microcode_update_one` | 769-778 | D0 | D0 (unchanged) | `start_secondary` (`smpboot.c:374`) and `enter_state` (`acpi/power.c:286`, `XSM_PRIV`). |
| `early_update_cache` | 780-805 | D0 | D0 / BOOT-only (unchanged) | `__init`; `microcode_init_cache` (821, 824) <- `__start_xen`. |
| `microcode_init_cache` | 807-827 | D0 | D0 / BOOT-only (unchanged) | `__init`; `__start_xen` (`setup.c:1877`). |
| `early_microcode_update_cpu` | 830-862 | D0 | D0 / BOOT-only (unchanged) | `__init`; `early_microcode_init` (914) <- `__start_xen`. |
| `early_microcode_init` | 864-926 | D0 | D0 / BOOT-only (unchanged) | `__init`; `__start_xen` (`setup.c:1327`). |
