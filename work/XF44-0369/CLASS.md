# Class Check — X44-0369 (`xen/crypto/vmac.c:1-1090`)

Setup class: `BOOT` (`xen/crypto/vmac.c:1-1090`, tree `r44`, 11 functions: 6 `built=yes`, 5 `built=no`).

## Summary

- **Moved to `G`:** `0` functions. No HVM or PVH qube, PV64 stub domain, or PCI-passthrough driver domain can reach any function in `xen/crypto/vmac.c` under Qubes OS defaults, directly or through data dom0 passes on.
- **Moved `BOOT -> D0`:** `6` functions (`vhash_abort`, `l3hash`, `vhash_update`, `vhash`, `vmac`, `vmac_set_key`). None of them run at boot or live in `.init.text`; all 6 execute solely post-boot during ACPI S3 suspend and resume when dom0 invokes `do_platform_op(XENPF_enter_acpi_sleep)` on a system launched via Intel TXT `tboot`.
- **Unbuilt (`not-built`, no runtime class move):** `5` functions (`nh_16_func`, `poly_step_func` lines 411-531, `poly_step_func` lines 558-624, `prime`, `main`). All 5 sit inside inactive preprocessor branches in the Qubes x86_64 release build (`VMAC_ARCH_64 == 1` disables the 32-bit `#elif VMAC_USE_SSE2` and `#else` paths; `VMAC_RUN_TESTS == 0` disables `prime` and `main`).

## Functions moved to another class (6)

All 6 compiled functions share the same exclusive runtime call chain from dom0's `XENPF_enter_acpi_sleep` hypercall, with no boot-time callers (`tboot_probe()`, `tboot_protect_mem_regions()`, and `tboot_parse_dmar_table()` do not call into `xen/crypto/vmac.c`):

1. `xen/crypto/vmac.c:vhash_abort` (651-660): `BOOT` -> `D0`
   - Path: `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:501-502`) -> `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330`) -> `enter_state_helper()` -> `enter_state(ACPI_STATE_S3)` (`power.c:171`) -> `do_suspend_lowlevel()` (`xen/arch/x86/acpi/wakeup_prot.S:31`) -> `acpi_enter_sleep_state(ACPI_STATE_S3)` (`power.c:452`) -> `tboot_sleep()` (`power.c:406`) -> `tboot_shutdown(TB_SHUTDOWN_S3)` (`xen/arch/x86/tboot.c:295,356-358`) and on wakeup `tboot_s3_resume()` (`tboot.c:476`) -> `tboot_gen_{domain,xenheap,frametable}_integrity()` (`tboot.c:232,262,290`) -> `vmac()` (`vmac.c:912`) -> `vhash()` (`vmac.c:867`) -> `vhash_abort()`.
2. `xen/crypto/vmac.c:l3hash` (663-701): `BOOT` -> `D0`
   - Path: same S3 suspend/resume chain -> `vmac()` (`vmac.c:912`) -> `vhash()` (`vmac.c:872`) -> `l3hash()`.
3. `xen/crypto/vmac.c:vhash_update` (705-768): `BOOT` -> `D0`
   - Path: same S3 suspend/resume chain -> `tboot_gen_domain_integrity()` (`tboot.c:216`, and via `update_iommu_mac()` at `tboot.c:168`), `tboot_gen_xenheap_integrity()` (`tboot.c:260`), and `tboot_gen_frametable_integrity()` (`tboot.c:282,286`) -> `vmac_update()` macro (`xen/include/crypto/vmac.h:122`) -> `vhash_update()`.
4. `xen/crypto/vmac.c:vhash` (772-873): `BOOT` -> `D0`
   - Path: same S3 suspend/resume chain -> `vmac()` (`vmac.c:912`) -> `vhash()`.
5. `xen/crypto/vmac.c:vmac` (877-923): `BOOT` -> `D0`
   - Path: same S3 suspend/resume chain -> `tboot_gen_{domain,xenheap,frametable}_integrity()` (`tboot.c:232,262,290`) -> `vmac()`.
6. `xen/crypto/vmac.c:vmac_set_key` (927-973): `BOOT` -> `D0`
   - Path: same S3 suspend/resume chain -> `tboot_gen_{domain,xenheap,frametable}_integrity()` (`tboot.c:205,244,275`) -> `vmac_set_key()`.

Note: `machine_restart()` (`xen/arch/x86/shutdown.c:567`) calls `tboot_shutdown(TB_SHUTDOWN_REBOOT)`, which skips the `if ( shutdown_type == TB_SHUTDOWN_S3 )` block (`tboot.c:325`) and never enters `xen/crypto/vmac.c`.

## Why no function moves to `G` under Qubes OS defaults

1. **Dom0-only hypercall gate (`XSM_PRIV`):** `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:254` before dispatching `XENPF_enter_acpi_sleep` (`:501`). Under Qubes defaults (`# CONFIG_XSM is not set` in `r44/xen/.config`), `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:606-610`) permits only `is_control_domain(current->domain)` (dom0). No HVM/PVH qube, PV64 stub domain, or PCI driver domain can trigger ACPI S3 entry.
2. **Intel TXT `tboot` gate (off under Qubes defaults):** `acpi_enter_sleep_state()` (`xen/arch/x86/acpi/power.c:456`) and `tboot_s3_resume()` (`xen/arch/x86/tboot.c:478`) both gate execution on `tboot_in_measured_env()` (`g_tboot_shared != NULL`). `g_tboot_shared` is set only during early boot in `tboot_probe()` (`tboot.c:96-119`) when the bootloader passes `tboot=<pa>` (`opt_tboot_pa`) pointing to a valid `tboot_shared_t` page (`TBOOT_SHARED_UUID`, `version >= 4`). Qubes OS does not boot through Intel TXT `tboot` by default, so `g_tboot_shared` stays `NULL` and no code in `xen/crypto/vmac.c` ever runs.
3. **No guest-controlled parameters or control-flow inputs even if `tboot` is enabled:**
   - `tboot_gen_domain_integrity()` (`tboot.c:208`) iterates only domains with `XEN_DOMCTL_CDF_s3_integrity`. In `r44`, Xen sets that flag only on dom0 (`create_dom0()` at `xen/arch/x86/setup.c:1042`); `tools/libs/light` never sets it on guest domains.
   - Even though dom0 RAM pages (or Xen `frame_table` / special xenheap pages) hashed by `vhash_update()` can hold guest-influenced bytes, `vhash_update()` treats `m[]` strictly as opaque 64-bit integer operands to `MUL64`/`ADD128` in `nh_vmac_nhbytes`; no message byte influences loop bounds, array indices, pointer offsets, or branches. All lengths passed to `vhash_update()` are either constant `PAGE_SIZE` (4096) or derived from host physical memory geometry (`pdx_group_valid`, `max_pdx`). Keys come from `g_tboot_shared->s3_key` (firmware/tboot) and nonces are hardcoded `{0}`.

## Per-function verification table

| Function | Lines | Built | Setup class | Verified class | Verdict |
|---|---:|---|---|---|---|
| `nh_16_func` | 307-408 | `no` | `BOOT` | `not-built` | `not-built` |
| `poly_step_func` | 411-531 | `no` | `BOOT` | `not-built` | `not-built` |
| `poly_step_func` | 558-624 | `no` | `BOOT` | `not-built` | `not-built` |
| `vhash_abort` | 651-660 | `yes` | `BOOT` | `D0` | `unreachable` |
| `l3hash` | 663-701 | `yes` | `BOOT` | `D0` | `unreachable` |
| `vhash_update` | 705-768 | `yes` | `BOOT` | `D0` | `lead` (`code-note`) |
| `vhash` | 772-873 | `yes` | `BOOT` | `D0` | `unreachable` |
| `vmac` | 877-923 | `yes` | `BOOT` | `D0` | `unreachable` |
| `vmac_set_key` | 927-973 | `yes` | `BOOT` | `D0` | `unreachable` |
| `prime` | 985-999 | `no` | `BOOT` | `not-built` | `not-built` |
| `main` | 1001-1088 | `no` | `BOOT` | `not-built` | `not-built` |
