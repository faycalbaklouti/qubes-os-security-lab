# Summary — Chunk X44-0204 (r44)

## Counts
- **Chunk:** `X44-0204` (`r44`, class `G`, 7 headers, 533 lines)
- **Functions reviewed:** 20
- **clean:** 11 (`ERR_PTR`, `PTR_ERR`, `IS_ERR`, `IS_ERR_OR_NULL`, `read_mmio`, `write_mmio`, `kexec_crash`, `debugtrace_dump`, `debugtrace_printk`, `dprintk`, `gdprintk`)
- **lead:** 1 (`iomem_deny_access`)
- **unreachable:** 6 (`__tolower`, `__toupper`, `mdelay`, `iomem_permit_access`, `kexec_early_calculations`, `set_kexec_crash_area_size`)
- **not-built:** 2 (`PTR_RET`, `kexec_crash_save_cpu`)
- **Ledger gate:** `ledger_check.py X44-0204 LEDGER.tsv` -> `OK X44-0204 rows=20`

## Leads by confidence
- **High defect confidence, low trigger under Qubes defaults:**
  - `X44-0204-01` (`xen/include/xen/iocap.h:46`, `iomem_deny_access()`): calls `memory_type_changed(d)` only when `!is_iommu_enabled(d) && !cache_flush_permitted(d)`, while `memory_type_changed()` (`xen/arch/x86/hvm/mtrr.c:791`) returns immediately unless `cache_flush_permitted(d)` is true. Thus `p2m_memory_type_changed(d)` never runs when revoking a domain's last I/O memory range, leaving stale non-WB / non-IPAT EPT entries in place on Intel EPT. Present in `r43`, `r44`, and newest upstream Xen (`119f9b8f47`), with an identical sibling variant outside this chunk in `xen/arch/x86/include/asm/iocap.h:38-48` (`ioports_deny_access()`). Trigger under Qubes defaults is `low` because `XEN_DOMCTL_iomem_permission` requires dom0 (`XSM_PRIV`), PCI-passthrough HVM driver domains run with IOMMU enabled (`is_iommu_enabled(d) == true`), and non-IOMMU HVM/PVH qubes are not dynamically granted and revoked `iomem_caps` ranges by default.

## `scope.tsv` reachability audit
`scope.tsv` assigns class `G` to every header in this chunk based on the highest class of any compile unit that inlines one of its functions. Checking actual call sites against Qubes defaults:
- `xen/include/xen/ctype.h`: **over-classified as `G`** — `__tolower` (`strncasecmp`) and `__toupper` (`simple_strtoul`/`simple_strtoull`) are reached only from boot/cmdline code, dom0 `XEN_SYSCTL_pm_op`, dom0 `hypfs`, and dom0 `hvm_save` (effective class `D0`/`BOOT`).
- `xen/include/xen/delay.h`: **over-classified as `G`** — `mdelay()` is reached only from boot, hardware NMI/panic/shutdown, debug console keyhandler, and dom0 CPU hotplug paths (effective class `D0`/`BOOT`).
- `xen/include/xen/err.h`: **accurate (`G`)** — `ERR_PTR`, `PTR_ERR`, `IS_ERR`, and `IS_ERR_OR_NULL` are called on guest-reachable HVM/PV emulation and grant cache flush paths (`PTR_RET` is ARM-only, not built).
- `xen/include/xen/io.h`: **accurate (`G`)** — `read_mmio` and `write_mmio` are reached on HVM/PVH MMIO trap emulation (`hvm/mmio.c`, `hvm/vmsi.c`, `vpci/msix.c`) and PV R/O MMIO page-fault emulation (`arch/x86/mm.c` via `pv/ro-page-fault.c`).
- `xen/include/xen/iocap.h`: **over-classified as `G` for its inline functions** — `iomem_permit_access` and `iomem_deny_access` are called only from `__hwdom_init`/boot functions (`dom0_build.c`, `hvm/io.c:vpci_mmcfg_deny_access`, `pci_amd_iommu.c`, `vtd/iommu.c`) and dom0-only `XEN_DOMCTL_iomem_permission` (`XSM_PRIV` in `common/domctl.c:409`). Its macros (`iomem_access_permitted`, `pirq_access_permitted`) are used on guest/stubdom paths.
- `xen/include/xen/kexec.h`: **over-classified as `G`** — `CONFIG_KEXEC` is disabled; `kexec_early_calculations` and `set_kexec_crash_area_size` are boot-only empty stubs, `kexec_crash_save_cpu` is not built, and `kexec_crash` is called only from `panic()` and `hwdom_shutdown()` (effective class `D0`/`BOOT`).
- `xen/include/xen/lib.h`: **accurate for call-site reachability (`G`)** — `dprintk` and `gdprintk` are called across guest paths, though all four inline functions in `lib.h` compile to empty no-op stubs under `NDEBUG` and `!CONFIG_DEBUG_TRACE`.

## Model record
- **Source review, caller tracing, bug-class checklist, duplicate/variant checks, and internal report drafting:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks occurred).
- **Fix code / public prose:** none written (defensive source-review lane only).
