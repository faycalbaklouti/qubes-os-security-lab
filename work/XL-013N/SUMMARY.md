# XL-013N Summary

Lane `XL-013N` evaluated the three `needs-lab` leads from `XV-012` (`X44-0112-04`, `X44-0113-02`, and `X44-0113-04`), verified their `r44`/`r43` source paths, Kconfig settings, compiled hypervisor symbols, and live `xenlab` runtime configurations (`xen44` release, `xen44` debug, `xen43` release, plus read-only bare-metal Qubes OS 4.3.2 checks on `perf3bm`, `perf2bm`, and `amd1bm`, all KSM-free), and ran benign PV64 normal-use XTF checks (3/3 `SUCCESS` on all three `xenlab` builds). No fix code, no public posts, and no judge queue items were created.

## Outcomes (`R/XL-013N/LAB.md`)

| Lead | Verdict | Concise summary |
|---|---|---|
| `X44-0112-04` | `blocked safety-policy` | Active cross-domain stale-TLB write into a pinned L1 page table declined under model safety policy. Verified unflushed `put_page_from_l1e()` drops from `mod_l1_entry()` (`r44 mm.c:2255`, `r43 mm.c:2258`) and `demote_l1_table()` (`r44 mm.c:1856`, `r43 mm.c:1860`), `_PAGE_GNTTAB == 0` in release builds, live `XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)` on `xen44`/`xen43`/`perf3bm`, compiled symbols, and 3/3 benign PV64 normal-use runs on `xen44` release, `xen44` debug, and `xen43` release. |
| `X44-0113-02` | `blocked safety-policy` | Active 2-vCPU race trigger for `Xen BUG at mm.c:2814` / pinned L4 refcount underflow declined under model safety policy. Verified `put_old_guest_table()` clearing `old_guest_table_partial` on `-EINTR` (`r44 mm.c:3193`, `r43 mm.c:3194`), unconditional release+debug `BUG_ON` at `mm.c:2814-2815`, 1-vCPU Qubes stubdom limit (`libxl_dm.c:2085`) vs multi-vCPU PV64 support, compiled symbols, and 3/3 benign PV64 normal-use runs on `xen44` release, `xen44` debug, and `xen43` release. |
| `X44-0113-04` | `blocked safety-policy` | Active unprivileged `DOMID_IO` `MMU_MACHPHYS_UPDATE` global M2P overwrite trigger declined under model safety policy. Verified `xsm_mmu_update()` `dom_io` exemption (`r44 dummy.h:652`, `r43 dummy.h:657`), missing `dom_io` rejection in `MMU_MACHPHYS_UPDATE` (`r44 mm.c:4217-4255`, `r43 mm.c:4220-4258`), `# CONFIG_XSM is not set` in `qubes-xen.config`, live e820/low-1MiB `dom_io` regions and unmodified `ro_m2p[0x10] = 0xffffffffffffffff` invariant, compiled symbols, and 3/3 benign `DOMID_SELF` normal-use runs on `xen44` release, `xen44` debug, and `xen43` release. |

## Defensive Fix Descriptions in Words (for a Claude Writer Lane; No Fix Code Written)

- **`X44-0112-04` (`xen/arch/x86/mm.c`, companion to `X44-0094-01`):** Ensure dropping a foreign writable `PGT_writable_page` reference in `put_page_from_l1e()` (reached from `mod_l1_entry()`, `demote_l1_table()`, grant-table mapping updates, and `ptwr_emulated_update()`) either flushes `l1e_owner->dirty_cpumask` before releasing the writable type reference or tracks foreign dirty CPUs so `_get_page_type()` flushes them before retyping the page to a page table or descriptor.
- **`X44-0113-02` (`xen/arch/x86/mm.c:3191-3195`):** In `put_old_guest_table()`, when `_put_page_type()` returns `-EINTR`, preserve the prior `v->arch.old_guest_table_partial` value instead of clearing it to `false` (only setting `old_guest_table_partial = true` on `-ERESTART`, or preserving it when `rc == -EINTR`).
- **`X44-0113-04` (`xen/arch/x86/mm.c:4217-4240` and/or `xen/include/xsm/dummy.h:646-657`):** Reject `pg_owner == dom_io` (or enforce `xsm_default_action` in `xsm_mmu_update()` whenever `flags & XSM_MMU_MACHPHYS_UPDATE` is set, rather than exempting `f == dom_io` for M2P updates).

## Deliverables and Cleanup

- Remote lane dir `/srv/qubes-lab/runs/completion-20261212/XL-013N/` on `aws`:
  - `LAB.md`, `SUMMARY.md`, `STATUS`
  - `scripts/xl013n-mm-normal/{Makefile,main.c}`, `scripts/dom0_collect.sh`, `scripts/run_normal_checks.sh`
  - `logs/`: `host-capacity.log`, `host-info.log`, `baremetal-ro-info.log`, `cleanup-verify.log`, and per-build (`xen44-release`, `xen44-debug`, `xen43-release`) `*-vm-info.log`, `*-info.log`, `*-dmesg.log`, `*-iomem.log`, `*-xtf-normal.log`, `*-serial.log`.
- Cleanup: all three `xenlab` VMs started by this lane (`XL-013N-xen44-release`, `XL-013N-xen44-debug`, `XL-013N-xen43-release`) were stopped with `xenlab stop` and verified removed (`logs/cleanup-verify.log`: zero running `XL-013N` VMs, zero `XL-013N` `disk.qcow2` overlays, zero `XL-013N` QEMU processes).

## Models Used (from Session Transcripts)

- **Upstream finder lanes (`XF44-0112`, `XF44-0113`):** `ai-gateway/gemini/gemini-4-neon` (from their `SUMMARY.md`).
- **Upstream verifier lane (`XV-012`):** Claude Opus 5.5 (`anthropic/claude-opus-5-5` and `ai-gateway-anthropic/claude-opus-5-5`, independent cross-family review; from `XV-012/SUMMARY.md`).
- **This lab lane (`XL-013N`, from `PI_SESSION_FILE` `2026-12-22T12-10-00-012Z_01a29da8-91cc-753a-8ae6-103cbb5e1703.jsonl`):**
  - `ai-gateway/gemini/gemini-4-neon` (primary session model, reasoning `xhigh`): initial setup, reading `XF44-0112`/`XF44-0113` `FINDINGS.md`, `XV-012` `VERIFY.md`, `r44` `mm.c`/`page.h`/`dummy.h`, `xenlab` README and capacity check; bare-metal read-only host checks (`perf3bm`, `perf2bm`, `amd1bm`); writing and running the benign PV64 normal-use XTF test (`xl013n-mm-normal`) and collection scripts across `xen44` release, `xen44` debug, and `xen43` release; verifying lab cleanup; and authoring `LAB.md`, `SUMMARY.md`, and `STATUS` (5 transient provider errors earlier in the session triggered temporary automatic fallback).
  - `ai-gateway/gemini/gemini-4-carbon` (automatic fallback during `gemini-4-neon` errors): verified additional `r44`/`r43` source preconditions (`paging.c`, `page_alloc.c`, `x86_64/mm.c`, `pv/domain.c`, `flask/hooks.c`, `libxl_dm.c`, `xen/.config`), recorded `aws` host capacity/info, and inspected XTF headers and `XL-011` normal-check structure before the session returned to `ai-gateway/gemini/gemini-4-neon`.
