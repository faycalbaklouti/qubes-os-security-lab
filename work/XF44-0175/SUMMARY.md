# Summary: XF44-0175 (Chunk X44-0175)

Chunk: `X44-0175` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main`) | File: `xen/xsm/xsm_core.c:1-231` (231 lines) | Priority: `G09 XSM`

## Function Counts
- Total functions: 7
- `clean`: 2 (`do_xsm_op`, `compat_xsm_op`)
- `lead`: 0
- `unreachable`: 0
- `not-built`: 5 (`parse_xsm_param`, `xsm_core_init`, `xsm_multiboot_init`, `xsm_dt_init`, `has_xsm_magic`)

## Leads by Confidence
- High: 0
- Medium: 0
- Low: 0
- Total leads: 0

## `scope.tsv` Reachability Check
`scope.tsv` assigns `xen/xsm/xsm_core.c` class `G` with the note: `"XSM hooks; with XSM off the dummy policy in dummy.h decides which domain may make each call"`.

- Class `G` is accurate: `do_xsm_op` (lines 221-224) and `compat_xsm_op` (lines 227-230) are compiled into `xsm/xsm_core.o` (`meta/r44/build/dwarf-functions.tsv:13742-13743`) and are directly reachable by untrusted HVM/PVH qubes, PV64 stub domains, and driver domains via hypercall `__HYPERVISOR_xsm_op` (27) and multicall (`xen/include/hypercall-defs.c:265`).
- Precision correction to the reachability note:
  1. Lines 21-219 (`parse_xsm_param`, `xsm_core_init`, `xsm_multiboot_init`, `xsm_dt_init`, `has_xsm_magic`) are inside `#ifdef CONFIG_XSM` and are not built under Qubes `xen/.config` (`# CONFIG_XSM is not set`); `xsm_dt_init` and `has_xsm_magic` are also inside `#ifdef CONFIG_HAS_DEVICE_TREE_DISCOVERY` (unset on x86). Even if `CONFIG_XSM` were enabled, all five are `__init` boot-time only.
  2. The two compiled functions (`do_xsm_op`, `compat_xsm_op`) do not perform access checks for other hypercalls. With `CONFIG_XSM` unset, they inline `xsm_do_xsm_op` (`xen/include/xsm/dummy.h:432-435`) and `xsm_do_compat_op` (`dummy.h:438-441`) and unconditionally return `-ENOSYS` without dereferencing `op`. `compat_xsm_op` is reachable only via `hvm32` (32-bit HVM/PVH guests and compat multicalls), not `pv32`, because `CONFIG_PV32` is unset.

## Cross-Checks & Gate
- `ledger_check.py X44-0175 LEDGER.tsv`: `OK X44-0175 rows=7`
- `r43` comparison (`trees/r43/xen/xsm/xsm_core.c`): `do_xsm_op` and `compat_xsm_op` are identical and `xen/.config` is identical; differences between `r43` and `r44` occur only inside compiled-out `#ifdef CONFIG_XSM` boot code (`xsm_multiboot_init` signature/`bootstrap_unmap()`, `CONFIG_HAS_DEVICE_TREE` -> `CONFIG_HAS_DEVICE_TREE_DISCOVERY`).
- Upstream `QubesOS/xen` (`dev-qubes`): commit `7f659ae00a` ("XSM: suppress hypercall when XSM=n") later suppressed compiling `do_xsm_op`/`compat_xsm_op` when `CONFIG_XSM=n`.
- XSA history: `XSA-295` (`cb8e0d28e8df`) modified compiled-out ARM DT `xsm_dt_init` (line 192); the fix remains intact in `r44`.

## Model Record
Verified from session transcript (`PI_SESSION_FILE`):
- Function-by-function source audit, caller/Kconfig/DWARF tracing, `LEDGER.tsv`/`LEDGER.times`, bug-class checklist (`CHECKLIST.md`), findings (`FINDINGS.md`), r43/upstream/XSA cross-checks, and `SUMMARY.md`: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 0 refusal fallbacks.
- Patch / public prose: none (defensive source-review lane only).
