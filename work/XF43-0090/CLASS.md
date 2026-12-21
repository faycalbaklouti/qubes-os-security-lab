# Class Verification for X43-0090 (`xen/common/efi/runtime.c:1-701`, tree `r43`)

No class changes (0 functions moved).

Every function in chunk `X43-0090` was verified against all direct callers (`xenidx.py callers` and full-tree grep across `trees/r43/xen/` and `trees/r43/tools/`), the `COMPAT` re-inclusion (`xen/common/efi/compat.c`), and Qubes OS 4.3 defaults (`# CONFIG_XSM is not set`, `# CONFIG_PV32 is not set`, `CONFIG_COMPAT=y`, dummy XSM in `xen/include/xsm/dummy.h`). All 12 functions remain `D0` (dom0/boot/host-reboot/dead-code only; no HVM/PVH qube, PV stub domain, or PCI driver domain path reaches any of them, directly or through dom0-forwarded guest data).

| Function | Lines | Setup class | Verified class | Reachability basis |
|---|---:|---|---|---|
| `efi_enabled` | 75-78 | D0 | D0 | `__init` boot setup, `default_reboot_type` (init/host reboot), and dom0-only `efi_get_info`/`efi_runtime_call`; `get_cmos_time` call disabled by `#undef USE_EFI_GET_TIME` |
| `efi_rs_enter` | 82-134 | D0 | D0 | Dom0-only `efi_runtime_call`/`efi_compat_runtime_call` (`xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:229`), host-reboot `efi_reset_system`, and dead/disabled `efi_get_time`/`efi_halt_system` |
| `efi_rs_leave` | 136-159 | D0 | D0 | Same callers as `efi_rs_enter` |
| `efi_get_time` | 161-180 | D0 | D0 | Sole caller `get_cmos_time` (`time.c:1262`) disabled by `#undef USE_EFI_GET_TIME` (`time.c:1249`, Qubes patch `0603`); boot/S3-resume only even if enabled |
| `efi_halt_system` | 182-193 | D0 | D0 | Dead code with zero callers in `r43` (removed upstream in `0f410b45de`) |
| `efi_reset_system` | 195-207 | D0 | D0 | Sole caller `machine_restart` (`shutdown.c:606`), reached only by `hwdom_shutdown`, dom0/serial debug key `R`, or host `panic()` |
| `wmemchr` | 211-219 | D0 | D0 | `__init` `get_argv` (`efi/boot.c:338,356`) and dom0-only `efi_runtime_call`/`efi_compat_runtime_call` (`runtime.c:493,546`) |
| `efi_get_info` (`efi_compat_get_info`) | 224-313 | D0 | D0 | Sole callers `do_platform_op`/`compat_platform_op` (`platform_hypercall.c:427`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:229` |
| `gwstrlen` | 315-330 | D0 | D0 | Static helper called only by dom0-only `efi_runtime_call`/`efi_compat_runtime_call` (`runtime.c:486,539`) |
| `cast_time` | 332-348 | D0 | D0 | Static inline helper called only by dom0-only `efi_runtime_call`/`efi_compat_runtime_call` (`runtime.c:390,412,429,457`) |
| `cast_guid` | 350-362 | D0 | D0 | Static inline helper called only by dom0-only `efi_runtime_call`/`efi_compat_runtime_call` (`runtime.c:516,563,602`) |
| `efi_runtime_call` (`efi_compat_runtime_call`) | 364-700 | D0 | D0 | Sole callers `do_platform_op`/`compat_platform_op` (`platform_hypercall.c:453`), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:229` |
