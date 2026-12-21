# Summary - XF44-0273

## Scope

- **Chunk:** `X44-0273`
- **Tree:** `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` patch queue; no Qubes patches touch either file)
- **Files:** `xen/arch/x86/cpu/microcode/core.c:1-961` (24 functions), `xen/arch/x86/cpu/microcode/intel.c:1-427` (13 functions); 1,388 lines total
- **Upstream comparison (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** `core.c` is byte-identical to `r44`; `intel.c` differs only by `70cbd9a08d` (`microcode_safe_to_load()` for Granite Rapids erratum GNR98), leaving `get_ext_sigtable()` unchanged. `r43` (Xen 4.19.6) has the identical `get_ext_sigtable()` defect at `intel.c:89-96`.
- **Initial class:** `D0`
- **Final class:** `D0` (0 class changes; no function moves to `G`)

## Counts

- **Total functions:** 37 (all `built=yes`)
- **clean:** 0
- **lead:** 1 (`code-note`, dom0/boot only: `X44-0273-01` at `xen/arch/x86/cpu/microcode/intel.c:96`)
- **unreachable:** 36 (dom0-only or boot-only)
- **not-built:** 0
- **Leads filed:** 1 (0 security, 1 `code-note`; ratings: `defect: medium`, `trigger under Qubes defaults: low`)
- **Class changes:** 0

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0273 LEDGER.tsv`: `OK X44-0273 rows=37` (exit code 0)

## Findings overview

- **Class check:** Every runtime entry point into `core.c` and `intel.c` (`XENPF_microcode_update`, `XENPF_microcode_update2`, `XENPF_cpu_online`, `XENPF_enter_acpi_sleep`, and `XEN_SYSCTL_cpu_hotplug`) is gated by `xsm_platform_op(XSM_PRIV)` or `xsm_sysctl(XSM_PRIV)` (`is_control_domain` under Qubes defaults with `CONFIG_XSM` disabled). `CONFIG_PV_SHIM` is not built, guest MSR handlers in `xen/arch/x86/msr.c` do not call into `microcode/`, `tools/misc/xen-ucode.c` is a dom0-only local-file CLI, and the remaining entry points are `__init` boot/EFI paths. Zero functions are reachable by an untrusted qube, stub domain, or driver domain.
- **Memory-safety `code-note` (`X44-0273-01`):** In `xen/arch/x86/cpu/microcode/intel.c:93-100`, `get_ext_sigtable()` checks raw `patch->totalsize > (MC_HEADER_SIZE + patch->datasize)` and indexes `&patch->data[patch->datasize]` instead of using `get_totalsize(patch)` and `get_datasize(patch)` like `microcode_sanity_check()`. For a malformed Intel microcode blob with `datasize == 0` and `totalsize >= 2048` (e.g., `2048`), `microcode_sanity_check()` treats `data_size` as `2000` (`ext_size == 0`) and skips extended signature table validation, while `get_ext_sigtable()` returns `&patch->data[0]`; `microcode_fits_cpu()` then reads an unvalidated 32-bit `ext->count` from `patch->data[0..3]` and reads out of bounds past the microcode buffer (up to ~51.5 GiB). Not a security issue under the Qubes threat model (dom0/boot only).

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0273--/2026-12-21T06-30-22-844Z_01a2974b-477c-7efa-850d-03a538c9c77e.jsonl`):

- **Input inspection, caller/XSM tracing, and class verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Full line-by-line source audit (`core.c` and `intel.c`) and ledger creation:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Upstream, `r43`, `xsa-history.tsv`, tracker duplicate, and `xenidx.py` variant checks:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Deliverable writing and `ledger_check.py` gate verification:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Refusal fallbacks:** none
