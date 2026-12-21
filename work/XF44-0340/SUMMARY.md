# Summary — XF44-0340 (Chunk X44-0340)

## Scope

- Chunk: `X44-0340` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue `9b0525df4bcc`, class `BOOT`, 1,233 lines, 5 functions)
- File: `xen/arch/x86/setup.c:1130-2362` (`__start_xen`, `init_xen_cap_info`, `remove_xen_ranges`, `io_bitmap_cb`, `setup_io_bitmap`)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 5 |
| `unreachable` | 4 |
| `lead` (boot/dom0-only `code-note`) | 1 |
| `clean` | 0 |
| `not-built` | 0 |
| Guest-reachable security leads | 0 |
| Class changes (`BOOT` -> other) | 0 |

## Reachability and Class Check

All 5 functions remain class `BOOT` under Qubes OS defaults (`CONFIG_XSM`, `CONFIG_LATE_HWDOM`, `CONFIG_PV_SHIM`, `CONFIG_PV32`, `CONFIG_KEXEC`, and `CONFIG_DEBUG` all unset). Because `!CONFIG_LATE_HWDOM`, `__hwdom_init` expands to `__init` (`xen/include/xen/init.h:81`), so every function in this chunk is placed in `.init.text`, runs at most once during BSP boot on trusted bootloader/firmware data, and is zeroed, unmapped, and freed by `init_done()` (`xen/arch/x86/setup.c:853-870`) before dom0 or any guest executes.

## Leads

| Lead ID | Location | Classification | Defect | Trigger under Qubes defaults | Confidence | Upstream status | Summary |
|---|---|---|---|---|---|---|---|
| `X44-0340-01` | `xen/arch/x86/setup.c:1909` | `code-note` | high | low | high | Fixed in `dev-qubes` `f93ffa1309cd` (unfixed in `r44` 4.22.0-1 and `r43` 4.19.6-9) | Conditional `xenheap_max_mfn()` in `__start_xen()` leaves `xenheap_bits == 0` when booting with `<= 5 TiB` RAM (`highmem_start == 0` in release builds), allowing dom0 `XENPF_mem_hotadd` above 5 TiB to supply xenheap pages mapped at `>= HYPERVISOR_VIRT_END` (PV guest PML4 slots `>= 272`) |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0340 LEDGER.tsv`: `OK X44-0340 rows=5` (exit 0).
- `FINDINGS.md` `## LEAD` header verified against `wave_status.py` regex `^## LEAD (\S+) \| ([^|:\s]+):(\d+) \|`.
- Duplicate search completed against newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`), `/srv/lanes/xenwave/xsa-history.tsv` (all 9 XSA commits touching `setup.c` checked), and `/srv/qubes-lab/tracker`.
- Cross-checked `r43` (`xen/arch/x86/setup.c:1739-1745` and `:2104-2188`).

## Model Record

Verified from session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF44-0340--/2026-12-21T07-34-11-898Z_01a29785-b4ba-7d1e-b847-dc453e322e37.jsonl`):

| Step | Model |
|---|---|
| Input inspection, caller/class check, source audit, duplicate/variant search, ledger and report writing | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`) |
| Refusal fallbacks triggered | none |
