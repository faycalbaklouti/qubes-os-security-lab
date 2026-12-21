# Class Check - X44-0315

No class changes (`0` functions moved to class `G`).

Chunk `X44-0315` covers `xen/lib/sha2-256.c:1-257` (13 functions, tree `r44`, initial class `D0`). All 12 built functions remain `D0` (boot-only or dom0-only via `do_platform_op`), and 1 function (`test_sha2_256`) is `not-built` under the Qubes `xen/.config` (and boot-only `__init __constructor` if enabled).

## Reachability verification

Every direct and transitive caller of `xen/lib/sha2-256.c` was traced across tree `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`) and newest upstream `/srv/qubes-lab/repos/xen` (`HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, where both `xen/lib/sha2-256.c` and `xen/include/xen/sha2.h` are byte-identical to `r44`):

- **Translation unit usage:** `xen/include/xen/sha2.h` is included by only two compiled objects in `r44` (`meta/r44/build/built-files.tsv:943`): `xen/lib/sha2-256.c` and `xen/arch/x86/cpu/microcode/amd.c`.
- **Exported API callers:** `sha2_256_init`, `sha2_256_update`, and `sha2_256_final` have zero external callers in `r44` or upstream; they are called only by `sha2_256()` (`xen/lib/sha2-256.c:205-207`). `sha2_256()` has only one compiled caller in `xen/`: `check_digest()` at `xen/arch/x86/cpu/microcode/amd.c:144` (plus the unbuilt self-test `test_sha2_256()` at `xen/lib/sha2-256.c:246`).
- **Call chain into `check_digest()`:** `check_digest()` is `static` and called solely by `amd_ucode_parse()` (`xen/arch/x86/cpu/microcode/amd.c:516`), registered as `amd_ucode_ops.parse` (`amd.c:567`, enabled via `CONFIG_MICROCODE_LOADING`, default `y` in `xen/arch/x86/Kconfig:333-335`) and installed into `ucode_ops` by `__init ucode_probe_amd()` (`amd.c:591`) on AMD Family >= 0x10 CPUs.
- **Entry points into `ucode_ops.parse` (`xen/arch/x86/cpu/microcode/core.c`):**
  1. Early boot: `ucode_parse()` (`core.c:187`) <- `__init early_microcode_load()` (`core.c:879`) <- `__init early_microcode_init()` (`core.c:960`) <- `__start_xen()` (`xen/arch/x86/setup.c:1247`), reading host boot modules/initrd before any domain runs.
  2. Pre-SMP boot cache init: `ucode_parse_dup()` (`core.c:181`) <- `__init microcode_init_cache()` (`core.c:735`, registered with `presmp_initcall` at `core.c:756`).
  3. Dom0 runtime hypercall: `ucode_parse_dup()` (`core.c:181`) <- `ucode_update_hcall_cont()` (`core.c:520`) <- `continue_hypercall_on_cpu(0, ...)` (`core.c:664`) <- `ucode_update_hcall()` (`core.c:634`) <- `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:343` for `XENPF_microcode_update` and `:357` for `XENPF_microcode_update2`; also compiled for 32-bit compat via `xen/arch/x86/x86_64/platform_hypercall.c:50`).
- **XSM / privilege gate under Qubes defaults:** `do_platform_op()` enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:254` before dispatching `op->cmd`. Under Qubes defaults (`# CONFIG_XSM is not set` in `xen/.config`), `xsm_platform_op()` (`xen/include/xsm/dummy.h:606-610`) invokes `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:98-100`), which checks `is_control_domain(current->domain)` (`xen/include/xen/sched.h:1164-1170` -> `evaluate_nospec(d->is_privileged)`). Unprivileged HVM/PVH qubes, PV64 stub domains, and PCI-passthrough driver domains all fail with `-EPERM` before `ucode_update_hcall()` is reached.
- **Dom0 toolstack data origin:** In `tools/`, the only caller of `XENPF_microcode_update*` is `xc_microcode_update()` (`tools/libs/ctrl/xc_misc.c:207-220`) <- `tools/misc/xen-ucode.c:176`, a dom0 utility reading host firmware files rather than guest-controlled data.
- **Unbuilt self-test:** `test_sha2_256` (`xen/lib/sha2-256.c:239-256`) is wrapped in `#ifdef CONFIG_SELF_TESTS` (`sha2-256.c:210-257`). `xen/Kconfig.debug:32-34` sets `default DEBUG` for `SELF_TESTS`, and Qubes `xen/.config` leaves `CONFIG_DEBUG` and `CONFIG_SELF_TESTS` unset (`built=no` in `chunks/X44-0315.tsv`, absent from `meta/r44/build/dwarf-functions.tsv`).

## Per-function summary

| File | Function | Lines | Initial class | Final class | Built | Justification |
|---|---|---:|---|---|---|---|
| `xen/lib/sha2-256.c` | `choose` | 13-16 | D0 | D0 | yes | Static helper called only by `sha2_256_transform` -> `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `majority` | 18-21 | D0 | D0 | yes | Static helper called only by `sha2_256_transform` -> `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `e0` | 23-26 | D0 | D0 | yes | Static helper called only by `sha2_256_transform` -> `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `e1` | 28-31 | D0 | D0 | yes | Static helper called only by `sha2_256_transform` -> `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `s0` | 33-36 | D0 | D0 | yes | Static helper called only by `blend` -> `sha2_256_transform` -> `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `s1` | 38-41 | D0 | D0 | yes | Static helper called only by `blend` -> `sha2_256_transform` -> `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `blend` | 43-50 | D0 | D0 | yes | Static helper called only by `sha2_256_transform` -> `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `sha2_256_transform` | 71-126 | D0 | D0 | yes | Static compression helper called only by `sha2_256_update`/`sha2_256_final` -> `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `sha2_256_init` | 128-142 | D0 | D0 | yes | Exported API with zero external callers; called only by `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `sha2_256_update` | 144-171 | D0 | D0 | yes | Exported API with zero external callers; called only by `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `sha2_256_final` | 173-198 | D0 | D0 | yes | Exported API with zero external callers; called only by `sha2_256` -> `amd.c:check_digest` (boot or dom0 `do_platform_op`). |
| `xen/lib/sha2-256.c` | `sha2_256` | 200-208 | D0 | D0 | yes | Sole compiled caller is `amd.c:check_digest:144` via boot microcode init or dom0-only `do_platform_op(XENPF_microcode_update*)` behind `xsm_platform_op(XSM_PRIV)`. |
| `xen/lib/sha2-256.c` | `test_sha2_256` | 239-256 | D0 | D0 | no | Compiled out (`#ifdef CONFIG_SELF_TESTS`, disabled because `CONFIG_DEBUG` is unset in Qubes `xen/.config`); boot-only `__init __constructor` if enabled. |
