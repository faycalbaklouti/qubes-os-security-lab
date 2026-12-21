# Summary - XF44-0339

## Scope

- **Chunk:** `X44-0339` (`tree r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` queue)
- **File and span:** `xen/arch/x86/setup.c:1-1129` (1,129 lines, 29 functions; no Qubes patches touch this file)
- **Setup class:** `BOOT`

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 29 |
| `built=yes` / `built=no` | 29 / 0 |
| Verdict: `unreachable` | 27 |
| Verdict: `lead` (`code-note`, boot-only) | 2 |
| Verdict: `clean` | 0 |
| Verdict: `not-built` | 0 |
| Security leads (guest-reachable) | 0 |
| Code-note leads (boot-only memory safety) | 2 |
| Class changes total | 2 (`2` `BOOT -> D0`, `0` `BOOT -> G`) |

## Class Changes (2)

- `srat_detect_node` (`xen/arch/x86/setup.c:415-429`): `BOOT -> D0` (called post-boot from `cpu_add()` via `XSM_PRIV`-gated `do_platform_op(XENPF_cpu_hotadd)`).
- `xen_msr_s_cet_value` (`xen/arch/x86/setup.c:888-892`): `BOOT -> D0` (called post-boot from `x86_64.S:41` on CPU online and `wakeup_prot.S:78` on ACPI S3 resume, both via `XSM_PRIV`-gated dom0 hypercalls).
- `0` functions moved to `G`. All 27 other functions remain `BOOT`.

## Leads (2 `code-note`, 0 security)

1. **`LEAD X44-0339-01` (`xen/arch/x86/setup.c:312`, `multiboot_fill_boot_info`, `code-note`, confidence `high`, `defect: medium`, `trigger under Qubes defaults: low`):** Stores unclamped `bi->nr_modules = mbi->mods_count` while populating at most `MAX_NR_BOOTMODS` (63) entries in `bi->mods[64]`. Because commit `365f408339` moved `early_microcode_init(bi)` (`setup.c:1246`) ahead of the `bi->nr_modules` clamp (`setup.c:1317-1324`), `early_microcode_load()` indexes `bi->mods[idx]` out of bounds when `mbi->mods_count >= 65` (OOB read under `ucode=scan`, OOB read and conditional write under `ucode=<N>` / `ucode=-1`). Present in `r44` and upstream `HEAD`; not present in `r43`.
2. **`LEAD X44-0339-02` (`xen/arch/x86/setup.c:562`, `move_memory`, `code-note`, confidence `high`, `defect: medium`, `trigger under Qubes defaults: low`):** `bootstrap_map_addr()` always maps `s` before `d` in `SYS_STATE_early_boot`, so virtual `d >= s + sz > s` always holds and `xen/arch/x86/string.c:memmove()` always copies backwards, silently corrupting overlapping downward physical moves (`dst < src < dst + size`, reachable for `bi->mods[0]` bzImage kernel with non-zero `headroom` straddling a 2 MiB-rounded-down E820 RAM end). In addition, the outer forward `while (size)` loop corrupts overlapping upward moves (`src < dst < src + size`) larger than `blksz` (504 MiB), and `unsigned int size` narrows `paddr_t bm->size` with potential 32-bit wrap in `sz + size`. Present in `r44`, `r43`, and upstream `HEAD`.

## Additional Observations (non-lead)

- `reinit_bsp_stack()` (`setup.c:896-947`) in `r44` already includes `local_irq_disable()` around `MSR_S_CET` activation (`acfd2631b9`). Upstream commit `30e2d8b4c5` later marked `wrmsr()` (`asm/msr.h`) and `wrss()` (`asm/shstk.h`) `always_inline` (and added a comment in `setup.c:918`) to prevent `#DF` if Xen is compiled with `-fno-early-inlining`; this defect lies in the header inline attributes rather than `setup.c` and does not trigger under standard Qubes `-O2` builds.
- `kexec_reserve_area()` (`setup.c:793-819`) has its body compiled out under Qubes `r44` (`CONFIG_KEXEC` unset) while remaining a `built=yes` empty function in DWARF.

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0339 LEDGER.tsv`: `OK X44-0339 rows=29` (exit 0).
- All 29 functions verified against `chunks/X44-0339.tsv`, `scope.tsv`, `xsa-history.tsv`, `xenidx.py`, full-tree `rg` caller sweep, `r43`, and newest upstream `ssh aws /srv/qubes-lab/repos/xen`.

## Model Record (from session transcript)

- **Source review, reachability/class verification, bug-class checklist, duplicate/variant checks, and deliverable authoring:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`). No refusal fallbacks occurred and no subagents were used.
