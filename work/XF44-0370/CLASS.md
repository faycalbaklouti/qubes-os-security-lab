# Class Check for Chunk X44-0370 (`xen/drivers/acpi/apei/{apei-base.c,apei-internal.h,apei-io.c}`)

Chunk: `X44-0370` | tree `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` queue; no Qubes patches touch these files) | setup class: `BOOT` | 692 lines | 30 functions (`29` `built=yes`, `1` `built=no`).

## Summary

- Moved to `G`: `0` functions. No HVM or PVH qube, PV64 stub domain, or PCI-passthrough driver domain can reach any function in `X44-0370` with attacker-controlled input under Qubes OS defaults, either directly or through data dom0 passes on.
- Moved `BOOT -> D0`: `19` functions. These functions execute not only during early boot (`erst_init`), or solely at runtime (`apei_exec_ctx_set_input`), when Xen handles a fatal hardware Machine Check Exception (`is_mc_panic = true` in `mc_panic()` or `mce_delayed_action()` -> `x86_mcinfo_dump()` -> `x86_mcinfo_apei_save()` -> `apei_write_mce()` -> `erst_write()` -> `__erst_write_to_storage(0)`). Per `/srv/lanes/xenwave/README.md`, runtime hardware-event paths such as machine checks belong to `D0`.
- Moved `BOOT -> NB`: `1` function (`apei_exec_run_optional`, `built=no`, unused `static inline` with zero callers anywhere in `r44`).
- Remain `BOOT`: `10` functions (all `__init`, invoked solely from `__init erst_init()` <- `__init acpi_boot_init()` <- `__start_xen()`).
- Total class changes: `20` (`19` `BOOT -> D0`, `1` `BOOT -> NB`, `0` moved to `G`).

## Reachability and Data-Origin Verification

Under Qubes OS defaults (`# CONFIG_XSM is not set` and `# CONFIG_DEBUG is not set` in `r44/xen/.config`, so `xen/include/xsm/dummy.h` governs hypercalls and `xen/include/xen/config.h:89` defines `NDEBUG`):

1. **Sole external consumer (`xen/drivers/acpi/apei/erst.c`):** Grepping the full `r44/xen` and `r44/tools` trees and running `xenidx.py callers` for all 30 functions confirms that `erst.c` is the only external file calling any function in `apei-base.c`, `apei-internal.h`, or `apei-io.c`. `hest.c` includes `apei-internal.h` but calls none of its functions.
2. **Boot initialization path (firmware only, `__init`):** `__start_xen()` (`xen/arch/x86/setup.c:1993`) -> `acpi_boot_init()` (`xen/arch/x86/acpi/boot.c:758`) -> `erst_init()` (`xen/drivers/acpi/apei/erst.c:781`). `erst_init()` maps and validates the firmware ACPI `ERST` table, calls `apei_exec_pre_map_gars()`, runs `erst_get_erange()` via `apei_exec_run()`, and calls `apei_pre_map(erst_erange.base, erst_erange.size)`. On failure it unwinds via `apei_exec_post_unmap_gars()`. All ten `__init` functions in `X44-0370` reside in `.init.text` and cannot run after boot.
3. **Runtime fatal-MCE panic path (hardware event only, `D0`):** `erst_write()` (`erst.c:603`) is called solely from `apei_write_mce()` (`xen/arch/x86/cpu/mcheck/mce-apei.c:88`) <- `x86_mcinfo_apei_save()` (`xen/arch/x86/cpu/mcheck/mce.c:890`) <- `x86_mcinfo_dump()` (`mce.c:939-940`, guarded by `if ( is_mc_panic )`). `is_mc_panic` is set to `true` only in `mc_panic()` (`mce.c:1697`, called from `mcheck_cmn_handler()` at `mce.c:514,523`) and `mce_delayed_action()` (`mce.c:1801`, `case MCER_RESET` in `mce_softirq()`), both immediately before `panic()`. Even on this runtime path, `erst_write()` copies the MCE record into `erst_erange.vaddr` inside `erst.c` and passes only the constant `offset = 0` and the trusted firmware `erst_tab` into `__erst_write_to_storage(0)` -> `apei_exec_*` / `apei_{read,write}`. No MCE record bytes or guest-controlled values ever enter `X44-0370`.
4. **Hypercall and dead-code exclusions:** `do_mca()` (`mce.c:1337`, PV-only) checks `xsm_do_mca(XSM_PRIV)` at `mce.c:1362` before `copy_from_guest()`. Under `dummy.h:97-100,613-617`, `XSM_PRIV` allows only `is_control_domain(current->domain)` (dom0), returning `-EPERM` to HVM/PVH qubes, PV stub domains, and driver domains. All other `erst.c` entry points (`erst_get_record_count`, `erst_get_next_record_id`, `erst_read`, `erst_read_next`, `erst_clear`) and their `mce-apei.c` wrappers are compiled out under `#ifndef NDEBUG`.

## Functions Moved `BOOT -> D0` (19 functions)

All 19 functions below run at runtime during fatal hardware MCE panic handling (`mcheck_cmn_handler()` -> `mc_panic()` or `mce_softirq()` -> `mce_delayed_action(MCER_RESET)` -> `x86_mcinfo_dump()` -> `x86_mcinfo_apei_save()` -> `apei_write_mce()` -> `erst_write()` -> `__erst_write_to_storage(0)`), and 18 of them also run at boot via `erst_init()` / `erst_get_erange()`.

| File | Function | Lines | Runtime Fatal-MCE Call Path |
|---|---|---:|---|
| `xen/drivers/acpi/apei/apei-base.c` | `apei_exec_ctx_init` | 57-71 | `__erst_write_to_storage` (`erst.c:460`) -> `erst_exec_ctx_init` (`erst.c:359`) -> `apei_exec_ctx_init` (also boot `erst_init`, `erst_get_erange`). |
| `xen/drivers/acpi/apei/apei-base.c` | `__apei_exec_read_register` | 73-84 | `__erst_write_to_storage` -> `apei_exec_run` -> `__apei_exec_run` -> `apei_exec_read_register` (`apei-base.c:92`) or `erst_exec_*` instruction handlers (`erst.c:120,126,155,169,197,214,235,241,258`) (also boot `erst_get_erange`). |
| `xen/drivers/acpi/apei/apei-base.c` | `apei_exec_read_register` | 86-98 | `__erst_write_to_storage` -> `apei_exec_run` -> `__apei_exec_run` -> `erst_ins_type[ACPI_ERST_READ_REGISTER].run` (`erst.c:280`) and `apei_exec_read_register_value` (`apei-base.c:105`) (also boot). |
| `xen/drivers/acpi/apei/apei-base.c` | `apei_exec_read_register_value` | 100-111 | `__erst_write_to_storage` -> `apei_exec_run` -> `__apei_exec_run` -> `erst_ins_type[ACPI_ERST_READ_REGISTER_VALUE].run` (`erst.c:284`) (also boot). |
| `xen/drivers/acpi/apei/apei-base.c` | `__apei_exec_write_register` | 113-130 | `__erst_write_to_storage` -> `apei_exec_run` -> `__apei_exec_run` -> `apei_exec_write_register` (`apei-base.c:135`) or `erst_exec_{store_var1,add_value,subtract_value}` (`erst.c:132,159,173`) (also boot). |
| `xen/drivers/acpi/apei/apei-base.c` | `apei_exec_write_register` | 132-136 | `__erst_write_to_storage` -> `apei_exec_run` -> `__apei_exec_run` -> `erst_ins_type[ACPI_ERST_WRITE_REGISTER].run` (`erst.c:288`) and `apei_exec_write_register_value` (`apei-base.c:144`) (also boot). |
| `xen/drivers/acpi/apei/apei-base.c` | `apei_exec_write_register_value` | 138-147 | `__erst_write_to_storage` -> `apei_exec_run` -> `__apei_exec_run` -> `erst_ins_type[ACPI_ERST_WRITE_REGISTER_VALUE].run` (`erst.c:292`) (also boot). |
| `xen/drivers/acpi/apei/apei-base.c` | `apei_exec_noop` | 149-153 | `__erst_write_to_storage` -> `apei_exec_run` -> `__apei_exec_run` -> `erst_ins_type[ACPI_ERST_NOOP].run` (`erst.c:296`) (also boot). |
| `xen/drivers/acpi/apei/apei-base.c` | `__apei_exec_run` | 159-202 | `__erst_write_to_storage` (`erst.c:461-485`) -> `apei_exec_run` (`apei-internal.h:55`) -> `__apei_exec_run` (also boot `erst_get_erange`). |
| `xen/drivers/acpi/apei/apei-internal.h` | `apei_exec_ctx_set_input` | 40-44 | `__erst_write_to_storage` (`erst.c:464`, sole caller in Qubes release builds with `NDEBUG`; never called at boot). |
| `xen/drivers/acpi/apei/apei-internal.h` | `apei_exec_ctx_get_output` | 46-49 | `__erst_write_to_storage` (`erst.c:475,484`) (also boot `erst_get_erange` at `erst.c:372,376,380`). |
| `xen/drivers/acpi/apei/apei-internal.h` | `apei_exec_run` | 53-56 | `__erst_write_to_storage` (`erst.c:461,465,468,472,481,485`) (also boot `erst_get_erange` at `erst.c:369,373,377`). |
| `xen/drivers/acpi/apei/apei-io.c` | `__apei_find_iomap` | 51-62 | `__erst_write_to_storage` -> `apei_{read,write}` -> `apei_{read,write}_mem` -> `__apei_ioremap_fast` (`apei-io.c:69`) -> `__apei_find_iomap` (also boot `apei_pre_map`/`apei_post_unmap`). |
| `xen/drivers/acpi/apei/apei-io.c` | `__apei_ioremap_fast` | 64-74 | `__erst_write_to_storage` -> `apei_{read,write}` -> `apei_{read,write}_mem` (`apei-io.c:235,263`) -> `__apei_ioremap_fast` (also boot `apei_pre_map`). |
| `xen/drivers/acpi/apei/apei-io.c` | `apei_check_gar` | 157-189 | `__erst_write_to_storage` -> `apei_{read,write}` (`apei-io.c:292,314`) -> `apei_check_gar` (also boot `apei_{pre_map,post_unmap}_gar`). |
| `xen/drivers/acpi/apei/apei-io.c` | `apei_read_mem` | 230-256 | `__erst_write_to_storage` -> `__apei_exec_{read,write}_register` -> `apei_read` (`apei-io.c:301`) -> `apei_read_mem` (also boot `erst_get_erange`). |
| `xen/drivers/acpi/apei/apei-io.c` | `apei_write_mem` | 258-285 | `__erst_write_to_storage` -> `__apei_exec_write_register` -> `apei_write` (`apei-io.c:320`) -> `apei_write_mem` (also boot `erst_get_erange`). |
| `xen/drivers/acpi/apei/apei-io.c` | `apei_read` | 287-307 | `__erst_write_to_storage` -> `__apei_exec_{read,write}_register` (`apei-base.c:77,121`) -> `apei_read` (also boot `erst_get_erange`). |
| `xen/drivers/acpi/apei/apei-io.c` | `apei_write` | 309-326 | `__erst_write_to_storage` -> `__apei_exec_write_register` (`apei-base.c:127`) -> `apei_write` (also boot `erst_get_erange`). |

## Functions Moved `BOOT -> NB` (1 function)

| File | Function | Lines | Justification |
|---|---|---:|---|
| `xen/drivers/acpi/apei/apei-internal.h` | `apei_exec_run_optional` | 59-62 | `built=no` in `chunks/X44-0370.tsv`; unused `static inline` with zero callers across the entire `r44` tree. |

## Functions Remaining `BOOT` (10 functions)

All 10 functions below are `__init` and invoked solely from `__init erst_init()` (`erst.c:781`) <- `__init acpi_boot_init()` (`xen/arch/x86/acpi/boot.c:758`) <- `__start_xen()` (`xen/arch/x86/setup.c:1993`):

- `xen/drivers/acpi/apei/apei-base.c`: `apei_exec_for_each_entry` (`208-234`), `pre_map_gar_callback` (`236-246`), `apei_exec_pre_map_gars` (`249-263`), `post_unmap_gar_callback` (`265-275`), `apei_exec_post_unmap_gars` (`278-282`).
- `xen/drivers/acpi/apei/apei-io.c`: `apei_range_map` (`78-97`), `apei_pre_map` (`104-137`), `apei_post_unmap` (`142-154`), `apei_pre_map_gar` (`192-210`), `apei_post_unmap_gar` (`213-228`).
