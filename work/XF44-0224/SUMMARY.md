# Summary — XF44-0224 (`X44-0224`, `tools/libs/light/libxl_dom.c:1-1465`, tree `r44`)

## Counts

- Chunk: `X44-0224` (`r44`, `tools/libs/light/libxl_dom.c:1-1465`, listed class `G`, priority `G11 dom0 tools`)
- Functions reviewed: `24`
- `clean`: `24`
- `lead`: `0`
- `unreachable`: `0`
- `not-built`: `0`
- `ledger_check.py`: `OK X44-0224 rows=24`
- `LEDGER.times`: 24 incremental per-function timestamps (`2026-12-21T04:14:26Z` to `2026-12-21T04:20:57Z`)

## Leads by Confidence

None (`0` security leads).

## Key Conclusions

1. **No guest-, stubdom-, or driver-domain-controlled input reaches X44-0224 under Qubes OS defaults.** All 24 functions execute in the dom0 toolstack (`libvirtd`/`xl` via `libxl`) on dom0 configuration, hypervisor dominfo/NUMA queries, dom0 firmware/kernel files, root-owned `/var/lib/xen/userdata-*` files, and four dom0-only-writable XenStore paths (`/libxl/<domid>/type`, `/tool/xenstored/domid`, `/tool/xenconsoled/domid`, `/local/domain/<domid>/vm`). The single `xc_map_foreign_range()` call (`hvm_build_set_params:750`) runs only on a brand-new paused HVM domain before guest or stubdom execution.
2. **`scope.tsv` reachability note correction:** `scope.tsv` assigns `tools/libs/light/libxl_dom.c` to class `G` stating that it reads guest/stubdom/driver-domain-writable XenStore nodes or QMP replies. Inspection of the file shows zero QMP calls, zero XenStore watches, and only dom0-only-writable XenStore reads; under Qubes OS defaults, `tools/libs/light/libxl_dom.c` is effectively class `D0`.
3. **Non-security dom0-only bugs observed (recorded in `FINDINGS.md`, not security leads):**
   - `numa_cmpf:130`: `uint64_t`-to-`int` subtraction truncation on >2 TiB NUMA free-memory deltas.
   - `numa_place_domain:178-189,202`: computed hard-affinity intersection `cpumap` is never assigned to `map`.
   - `hvm_build_set_xs_values:795`, `libxl__build_hvm:1124,1179`: unguarded reads of inactive `info->u.hvm.*` union fields on `LIBXL_DOMAIN_TYPE_PVH` builds (zeroed union tail past `sizeof(u.pvh)`).
   - `libxl__userdata_store:1337`: returns positive `errno` from `userdata_delete()` instead of a negative `ERROR_*` libxl code when `datalen == 0`.
   - `libxl__userdata_retrieve:1428`: `assert(!*data_r)` checks caller's out-parameter instead of local `data` on empty userdata files.
   - `libxl__build_post:466` -> `libxl__get_targetmem_fudge` (`libxl_internal.h:4706`, outside chunk): XSA-153 PoD `LIBXL_MAXMEM_CONSTANT` fudge checks `info->type == LIBXL_DOMAIN_TYPE_HVM` instead of `!= LIBXL_DOMAIN_TYPE_PV`, omitting PVH PoD guests' initial balloon margin.
4. **Upstream / r43 check:** Verified `r43` vs `r44` diff (`libxl_dom.c`) and checked upstream `/srv/qubes-lab/repos/xen` (`dev-qubes`); no newer commits touched `libxl_dom.c` after `r44`, and XSA-153, XSA-160, and XSA-409 history was audited.

## Model Record (from session transcript)

- Source review, caller/ACL tracing, 12-class audit, ledger & report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, 100% of assistant turns; no refusal fallback).
- Code/prose submitted upstream: none (source review only; no patches, PRs, issues, or mails prepared).
