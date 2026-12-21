# Summary -- XF43-0108 (Chunk X43-0108)

Reviewed all 15 lines and 1 function in `xen/arch/x86/include/asm/mach-default/bios_ebda.h:1-15` in the `r43` Xen tree (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9), verified its `BOOT` reachability class against Qubes OS 4.3 defaults, checked `r44` and newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen`, where commit `b80c535794` dropped this header and folded `get_bios_ebda()` into `xen/arch/x86/mpparse.c:735-740`), checked `xsa-history.tsv` and `/srv/qubes-lab/tracker/`, and validated `LEDGER.tsv` with `ledger_check.py` (`OK X43-0108 rows=1`).

## Counts

| Metric | Count |
|---|---:|
| Total functions | 1 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` | 1 (boot/firmware only) |
| `not-built` | 0 |
| Class changes | 0 (remains `BOOT`) |

## Key findings

- `get_bios_ebda()` (`xen/arch/x86/include/asm/mach-default/bios_ebda.h:8-13`) is included only by `xen/arch/x86/mpparse.c:33` and called only from `__init find_smp_config()` (`mpparse.c:773`) <- `__init __start_xen()` (`setup.c:1790`) during early legacy-BIOS boot before any domain exists.
- No security leads and no dom0/boot memory-safety `code-note` defects: physical address `0x40E` is 2-byte aligned inside the compile-time 2 MiB `l1_directmap` (`xen/arch/x86/boot/x86_64.S:92-104`), and `address <<= 4` on a 16-bit unsigned value widened to 32-bit `unsigned int` cannot overflow.

## Model record

From the session transcript (`/root/.omo/agent/sessions/--srv-lanes-XF43-0108--/2026-12-21T08-10-13-640Z_01a297a6-b108-7fe6-9a2d-5d51158b2c34.jsonl`):
- Every step (input inspection, caller tracing, class check, source and memory-safety review, ledger generation and gate verification, and deliverable writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback occurred.
- Models used: `ai-gateway/gemini/gemini-4-neon` (all steps).
