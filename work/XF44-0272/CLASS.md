# Class Verification for X44-0272

Class changes: 0 (no function moved to `G`; chunk remains `D0`).

## Justification

Chunk `X44-0272` covers `xen/arch/x86/cpu/microcode/amd-patch-digests.c:1-370` (0 functions; read-only `patch_digests[]` table included by `amd.c:101`) and `xen/arch/x86/cpu/microcode/amd.c:1-691` (14 functions, all `built=yes`).

All entry points into `amd.c` were traced across `xen/` and `tools/` under Qubes OS defaults (`# CONFIG_XSM is not set`, `# CONFIG_PV32 is not set`, PVH AppVMs, PV64 stub domains, PCI driver domains):

1. **Runtime hypercall entry (`XENPF_microcode_update` / `XENPF_microcode_update2`):**
   - `xen/arch/x86/platform_hypercall.c:242` `do_platform_op()` (and `compat_platform_op()` via `xen/arch/x86/x86_64/platform_hypercall.c`) calls `xsm_platform_op(XSM_PRIV, op->cmd)` at line 254 and immediately returns on error before reaching `XENPF_microcode_update` (line 333) or `XENPF_microcode_update2` (line 347) -> `ucode_update_hcall()` (`core.c:634`) -> `ucode_update_hcall_cont()` (`core.c:489`).
   - Under `# CONFIG_XSM is not set`, `xsm_platform_op()` (`xen/include/xsm/dummy.h:606`) evaluates `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:89-93`), which permits only `is_control_domain(src)` (dom0) and returns `-EPERM` to HVM/PVH qubes, PV stub domains, and PCI driver domains.
   - No toolstack component forwards guest-controlled data (xenstore, device model, or guest buffers) into `XENPF_microcode_update*`; the sole userspace caller in Xen tools is `tools/libs/ctrl/xc_misc.c:207` `xc_microcode_update()`, invoked only by `tools/misc/xen-ucode.c:176` on a dom0-local file path.
   - Functions reached on this dom0-only runtime path (also reachable during boot/AP-bringup/S3-resume as noted below): `cmp_patch_id`, `check_digest`, `verify_patch_size`, `check_final_patch_levels`, `compare_revisions`, `microcode_fits_cpu`, `amd_compare`, `check_min_rev`, `amd_ucode_load`, `scan_equiv_cpu_table`, `amd_ucode_parse`.

2. **AP bringup / CPU hotplug / ACPI S3 resume:**
   - `xen/arch/x86/smpboot.c:368` `start_secondary()` and `xen/arch/x86/acpi/power.c:266` `enter_state()` call `microcode_update_one()` (`core.c:669`), invoking `collect_cpu_info()` and `amd_ucode_load()` (which in turn calls `microcode_fits_cpu`, `compare_revisions`, `check_final_patch_levels`, `check_min_rev`) on the cached dom0/boot patch and host hardware MSRs/CPUID. Runtime CPU hotplug and S3 suspend are themselves dom0-only `platform_op` calls behind `xsm_platform_op(XSM_PRIV)`.

3. **Early boot (`__init`) functions:**
   - `ucode_probe_amd()` (`amd.c:573-592`) is called solely by `early_microcode_init()` (`core.c:922`) <- `__start_xen()` (`xen/arch/x86/setup.c:1247`).
   - `amd_check_entrysign()` (`amd.c:615-691`) is called solely by `early_microcode_load()` (`core.c:774`) <- `early_microcode_init()` (`core.c:960`) <- `__start_xen()` (`setup.c:1247`).
   - Both are `__init` boot-only functions inside a `D0` file; neither is reachable by any guest or runtime caller, so they require no promotion to `G` and do not change the chunk's `D0` class.

4. **Guest MSR and `cpu_sig` consumers:**
   - Guest reads/writes to `MSR_AMD_PATCHLEVEL` (`0x8b`) and `MSR_AMD_PATCHLOADER` (`0xc0010020`) are handled directly in `xen/arch/x86/msr.c` (`:128`, `:178-195`, `:453-475`) and never call into `amd.c`.
   - Other consumers of `per_cpu(cpu_sig)` (`apic.c`, `cpu/amd.c`, `spec_ctrl.c`, `tsx.c`, `platform_hypercall.c:720`) only read the cached revision and never call into `amd.c`.
