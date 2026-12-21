# Summary - XF43-0114

## Scope

- **Chunk:** `X43-0114` (`tree r43`, Xen 4.19.6 + `qubes-vmm-xen` `release4.3` queue at rel 9)
- **File and span:** `xen/common/earlycpio.c:1-151` (151 lines, 1 function; no Qubes patches touch this file)
- **Setup class:** `BOOT`

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 1 |
| `built=yes` / `built=no` | 1 / 0 |
| Verdict: `lead` (`code-note`, boot-only) | 1 |
| Verdict: `unreachable` | 0 |
| Verdict: `clean` | 0 |
| Verdict: `not-built` | 0 |
| Security leads (guest-reachable) | 0 |
| Code-note leads (boot-only memory safety) | 1 |
| Class changes total | 0 (`0` `BOOT -> G`, `0` `BOOT -> D0`) |

## Class Check

- `find_cpio_data` (`xen/common/earlycpio.c:71-150`) remains `BOOT`. It is annotated `__init`, linked via `common/earlycpio.init.o`, zeroed and unmapped by `init_done()` (`xen/arch/x86/setup.c:755-777`), and called solely from `microcode_scan_module()` (`xen/arch/x86/cpu/microcode/core.c:196`) during `__start_xen()` (`setup.c:1327,1877`) on trusted bootloader multiboot modules from dom0 `/boot`. No guest, stub domain, or driver domain can reach it.

## Leads (1 `code-note`, 0 security)

- **`LEAD X43-0114-01`** (`xen/common/earlycpio.c:138`, `code-note`, confidence `high`, `defect: low`, `trigger under Qubes defaults: low`): `find_cpio_data()` does not validate that a matching CPIO entry's filename `[p, p + ch[C_NAMESIZE])` is NUL-terminated before calling `strlcpy(cd.name, p + mypathsize, MAX_CPIO_FILE_NAME)` (which calls unbounded `strlen()`) and `printk("File %s exceeding MAX_CPIO_FILE_NAME [%d]\n", p, MAX_CPIO_FILE_NAME)` (which calls unbounded `strlen()` in `vsprintf.c:142`), causing an out-of-bounds read past `ch[C_NAMESIZE]` and past `data + len` on a malformed CPIO entry. Still present in `r44` and upstream Xen `HEAD` (`119f9b8f47`, `xen/lib/earlycpio.c:124-137`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X43-0114 LEDGER.tsv` passed: `OK X43-0114 rows=1`.

## Model Record

- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF43-0114--/2026-12-21T08-10-32-761Z_01a297a6-fbb9-74fc-949b-12a8b2be4f7f.jsonl`
- Model used for all steps (class check, source review, duplicate/variant checks, ledger and report writing): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
