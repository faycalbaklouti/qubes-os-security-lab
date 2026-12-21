# Summary — XF44-0215 (`X44-0215`, `tools/libs/light/libxl_create.c:1-1466`)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 18 |
| `clean` | 16 |
| `lead` | 0 |
| `unreachable` | 2 |
| `not-built` | 0 |

Unreachable functions (both compiled, `built=yes`, but not reached under Qubes OS defaults and carrying no guest-controlled inputs):
- `domcreate_vgt_instance` (`libxl_create.c:34-57`): invoked only when `hvm.vga.kind == LIBXL_VGA_INTERFACE_TYPE_XENGT` (Intel GVT-g, unused under Qubes defaults).
- `domcreate_bootloader_console_available` (`libxl_create.c:1452-1458`): invoked only when an external dom0 bootloader (`pygrub`) is configured (unused under Qubes defaults).

## Leads by Confidence

None (0 leads).

## Key Audit Observations

- `ledger_check.py`: `OK X44-0215 rows=18` (all 18 functions logged incrementally in source order in `LEDGER.tsv` with timestamps in `LEDGER.times`).
- `scope.tsv` reachability check: `scope.tsv` marks `tools/libs/light/libxl_create.c` as class `G` because libxl reads guest-/stubdom-/driver-domain-writable xenstore nodes or QMP replies. In lines 1-1466, no guest-writable xenstore nodes or QMP replies are read (those reads live in lines 2049-2335); the security-relevant role of lines 1-1466 is creating the xenstore ACL boundary (`noperm`/`roperm`/`rwperm`) and passing hypervisor creation/IOMMU/PoD/altp2m settings in `libxl__domain_make` and `libxl__domain_config_setdefault`.
- Dom0-only non-security bugs observed (out of threat model, not queued as leads): `gc`-allocated `b_info->vcpu_hard_affinity` (236) and `b_info->bootloader_user` (504, XSA-443 env var) freed later by `libxl_domain_build_info_dispose`; positive `-ERROR_INVAL` return (482); `RANDOM_DOMID` `libxl__random_bytes` error breaking to `assert` (736-738); unchecked `xs_transaction_start`/`libxl__xs_mknod`/`xs_write` return values and duplicate `%s/error` `mknod` from Qubes patch 600 (868-984); `max_memkb` paging/IOMMU calculation before `LIBXL_MEMKB_DEFAULT` resolution (1293-1311); `NULL` `pvshim_cmdline` passed to `GCSPRINTF` on PVH without pvshim (601-604).

## Model Record (from session transcript)

- Source review, caller/input tracing, XSA history check, bug-class checklist, ledger verification, and deliverables: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns in session transcript; no refusal fallbacks).
