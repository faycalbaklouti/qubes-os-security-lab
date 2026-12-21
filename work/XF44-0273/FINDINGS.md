# Findings - X44-0273

No guest-reachable security vulnerabilities were found in chunk `X44-0273` (`xen/arch/x86/cpu/microcode/core.c:1-961` and `xen/arch/x86/cpu/microcode/intel.c:1-427`, tree `r44`). All 37 functions remain outside G-class (dom0-only via `XSM_PRIV` or boot-only).

One clear memory-safety defect in `xen/arch/x86/cpu/microcode/intel.c` (reachable only via dom0 `XENPF_microcode_update` / `XENPF_microcode_update2` or early boot modules) is recorded below as a `code-note` lead, not a security issue under the Qubes OS threat model.

## LEAD X44-0273-01 | xen/arch/x86/cpu/microcode/intel.c:96 | code-note: get_ext_sigtable() reads raw patch->totalsize and patch->datasize instead of get_totalsize()/get_datasize(), causing an unbounded out-of-bounds read in microcode_fits_cpu()

- **Classification:** `code-note` (clear memory-safety defect; not a security issue under the Qubes OS threat model because only trusted dom0 or host boot modules can supply microcode blobs).

- **Defect description:**
  `intel.c` defines helper functions `get_datasize()` and `get_totalsize()` (`intel.c:77-85`) to interpret zero size fields as the legacy Pentium Pro/II sizes (`2000` and `2048` bytes):

  ```c
  static uint32_t get_datasize(const struct microcode_patch *patch)
  {
      return patch->datasize ?: PPRO_UCODE_DATASIZE;
  }

  static uint32_t get_totalsize(const struct microcode_patch *patch)
  {
      return patch->totalsize ?: PPRO_UCODE_DATASIZE + MC_HEADER_SIZE;
  }
  ```

  `microcode_sanity_check()` (`intel.c:152-230`) uses these helpers consistently (`total_size = get_totalsize(patch)`, `data_size = get_datasize(patch)`, `ext_size = total_size - data_size - MC_HEADER_SIZE`) to decide whether an extended signature table exists and to validate `ext->count` against `ext_size` at `&patch->data[data_size]`.

  However, `get_ext_sigtable()` (`intel.c:93-100`) inspects the raw header fields `patch->totalsize` and `patch->datasize` instead of calling `get_totalsize(patch)` and `get_datasize(patch)`:

  ```c
  static const struct extended_sigtable *get_ext_sigtable(
      const struct microcode_patch *patch)
  {
      if ( patch->totalsize > (MC_HEADER_SIZE + patch->datasize) )
          return (const void *)&patch->data[patch->datasize];

      return NULL;
  }
  ```

  When an Intel microcode header has `patch->datasize == 0` and `patch->totalsize >= 2048` (a multiple of 1024, for example `patch->totalsize == 2048` with a valid 32-bit checksum over the 2048-byte blob):
  1. `intel_ucode_parse()` (`intel.c:349-359`) verifies `size >= 2048` and calls `microcode_sanity_check(mc)`.
  2. `microcode_sanity_check()` computes `total_size = 2048`, `data_size = get_datasize(patch) = 2000`, and `ext_size = 2048 - 2000 - 48 = 0`, then returns `0` immediately at `intel.c:190` without validating any extended signature table. (Similarly, if `patch->datasize == 0` and `patch->totalsize >= 4096` with a valid extended signature table at `&patch->data[2000]`, `microcode_sanity_check()` validates `&patch->data[2000]`, not `&patch->data[0]`.)
  3. `intel_ucode_parse()` then calls `microcode_fits_cpu(mc)` (`intel.c:367`). If the main header `(mc->sig, mc->pf)` does not match the current CPU, `microcode_fits_cpu()` calls `get_ext_sigtable(mc)` (`intel.c:268`).
  4. `get_ext_sigtable()` evaluates `patch->totalsize > (MC_HEADER_SIZE + patch->datasize)` as `2048 > (48 + 0)` (true) and returns `(const void *)&patch->data[0]`, pointing at the start of the raw microcode payload rather than a validated `struct extended_sigtable`.
  5. `microcode_fits_cpu()` (`intel.c:269-271`) reads `ext->count` from the unvalidated first 4 bytes of `patch->data[0..3]` (any 32-bit value up to `0xffffffff`) and loops `for ( i = 0; i < ext->count; ++i )`, reading `ext->sigs[i].sig` and `ext->sigs[i].pf` at byte offsets `48 + 20 + 12 * i`. For a 2048-byte blob, any `ext->count > 165` reads out of bounds past the end of `patch` (the `xmalloc_flex_struct` `ucode_buf` heap buffer in late loading, or the bootstrap-mapped boot module in early loading) up to ~51.5 GiB, causing a hypervisor out-of-bounds read and page fault crash (or falsely matching adjacent heap memory as a CPU signature).

  In the symmetric mixed-field case (`patch->totalsize == 0` and `0 < patch->datasize < 2000` with a valid extended signature table at `&patch->data[patch->datasize]`), `microcode_sanity_check()` validates the table while `get_ext_sigtable()` evaluates `0 > (48 + patch->datasize)` as false and silently returns `NULL`.

  Fixing `get_ext_sigtable()` to use `get_totalsize(patch)` and `get_datasize(patch)` (and optionally rejecting mixed zero/non-zero `datasize` and `totalsize` in `microcode_sanity_check()` per Intel SDM Vol. 3A Section 9.11.1) restores the invariant between validation and lookup.

- **Path (entry point to defective line):**
  - Runtime dom0 path:
    1. `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, `x86_64/platform_hypercall.c:12`): enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:254`, then dispatches `XENPF_microcode_update` (`platform_hypercall.c:343`) or `XENPF_microcode_update2` (`platform_hypercall.c:357`) to `ucode_update_hcall()`.
    2. `ucode_update_hcall()` (`xen/arch/x86/cpu/microcode/core.c:634-665`): allocates `ucode_buf`, copies blob from dom0, queues `ucode_update_hcall_cont()` on CPU 0 (`core.c:664`).
    3. `ucode_update_hcall_cont()` (`core.c:489, 520`) -> `ucode_parse_dup()` (`core.c:179-182`) -> `intel_ucode_parse()` (`xen/arch/x86/cpu/microcode/intel.c:336, 359, 367`).
    4. `microcode_fits_cpu()` (`intel.c:255, 268-271`) -> `get_ext_sigtable()` (`intel.c:93-100`).
  - Early boot path:
    1. `__start_xen()` (`xen/arch/x86/setup.c:1247`) -> `early_microcode_init()` (`core.c:915, 960`) -> `early_microcode_load()` (`core.c:765, 877`) -> `ucode_parse()` (`core.c:185-188`) -> `intel_ucode_parse()` (`intel.c:336, 367`) -> `microcode_fits_cpu()` (`intel.c:268`) -> `get_ext_sigtable()` (`intel.c:93-100`).
    2. Also `microcode_init_cache()` (`core.c:701, 735`, `presmp_initcall`) -> `ucode_parse_dup()` -> `intel_ucode_parse()`.

- **Preconditions under Qubes OS defaults:**
  - Host CPU is Intel (`boot_cpu_data.vendor == X86_VENDOR_INTEL`) with microcode loading enabled (`CONFIG_MICROCODE_LOADING=y` by default in Xen Kconfig and built in Qubes `r44`/`r43`; `can_load_microcode()` returns true; BSP `cpu_sig.rev != ~0`).
  - Under Qubes OS defaults, `CONFIG_XSM` is disabled (`# CONFIG_XSM is not set` in `xen/.config`), so `xsm_platform_op(XSM_PRIV, ...)` calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` -> `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:97-100`). Only dom0 can invoke `XENPF_microcode_update` / `XENPF_microcode_update2`, and `tools/misc/xen-ucode.c:176` is the only toolstack caller (reading a local dom0 file). No HVM/PVH qube, stub domain, or driver domain can reach this code.
  - Requires a malformed Intel microcode blob whose header sets `hdrver == 1`, `ldrver == 1`, `datasize == 0`, `totalsize >= 2048` (multiple of 1024), valid 32-bit checksum over `MC_HEADER_SIZE + 2000`, non-matching main `(sig, pf)`, and `data[0..3]` > 165 (for `totalsize == 2048`).

- **Duplicate search:**
  - **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** Still present unchanged at `xen/arch/x86/cpu/microcode/intel.c:93-100`. Introduced by `e54b20ef50` (`x86/ucode/intel: Clean up microcode_update_match()`), touched structurally in `e0d1871b3d` (`x86/ucode/intel: Fold structures together`), and untouched by later commits `8752ad83e7` (`xen/ucode: Make Intel's microcode_sanity_check() stricter`) and `70cbd9a08d` (`x86/ucode: Work around Granite Rapids erraturm GNR98`).
  - **`r43` tree (Xen 4.19.6 + Qubes `release4.3`):** Identical bug present in `xen/arch/x86/cpu/microcode/intel.c:89-96` (`get_ext_sigtable()`) called by `microcode_update_match()` (`intel.c:265`).
  - **`xsa-history.tsv`:** No XSAs touch `xen/arch/x86/cpu/microcode/core.c` or `intel.c` (`-`).
  - **Public tracker (`/srv/qubes-lab/tracker`):** No advisory, proof, or work note references `get_ext_sigtable` or this defect.
  - **Variants checked:** Ran `xenidx.py similar r44:xen/arch/x86/cpu/microcode/intel.c:get_ext_sigtable -k 10` and `xenidx.py query --tree r44 'microcode extended signature table datasize totalsize bounds check' -k 10`. Checked `microcode_sanity_check()` (uses `get_totalsize()`/`get_datasize()` consistently), `amd.c:verify_patch_size()` (different container format without an extended signature table), and `mce_intel.c:intel_get_extended_msrs()` (unrelated MCE register recording). No other raw-field-vs-helper mismatch exists in `core.c` or `intel.c`.

- **Ratings:**
  - `defect: medium` — Clear spatial memory-safety bug (unbounded out-of-bounds read past the microcode heap buffer or mapped boot module in `microcode_fits_cpu()` after bypassing `microcode_sanity_check()`), causing a hypervisor `#PF` crash or misreading adjacent heap memory as extended CPU signatures, though strictly limited to trusted dom0 or boot-module inputs.
  - `trigger under Qubes defaults: low` — `code-note` only; gated by `xsm_platform_op(XSM_PRIV)` (`is_control_domain`) under Qubes defaults (`CONFIG_XSM` off), unreachable from any qube, stub domain, or driver domain, and genuine Intel microcode containers do not combine `datasize == 0` with `totalsize >= 2048`.

## Non-lead dom0-only code hygiene notes

The following minor issues in `core.c` were noted during the full read and do not meet either lead criterion (dom0-only and not spatial/temporal memory-safety defects):

1. `xen/arch/x86/cpu/microcode/core.c:664` (`ucode_update_hcall`): if `continue_hypercall_on_cpu(0, ucode_update_hcall_cont, buffer)` fails (for example, `-ENOMEM` when allocating `struct migrate_info` in `xen/common/domain.c:2481`, or `-EINVAL` if CPU 0 were offline), `ucode_update_hcall()` returns the error without calling `xfree(buffer)`, leaking the allocated `ucode_buf`.
2. `xen/arch/x86/cpu/microcode/core.c:328,350,368` (`microcode_nmi_callback`, `secondary_thread_fn`, `primary_thread_fn`): per-CPU `loading_err` is not cleared to `0` before `stop_machine_run()` in `ucode_update_hcall_cont()`, so if a subsequent late update aborts before a CPU's NMI callback executes, `secondary_thread_fn()` or `primary_thread_fn()` can return a stale error value from an earlier failed update.
