# Summary for XF44-0328 (chunk X44-0328)

## Scope

- **Chunk:** `X44-0328`
- **Tree:** `r44` (Xen 4.22.0 + Qubes `qubes-vmm-xen` `main` queue; both files are byte-identical in upstream `QubesOS/xen` `dev-qubes` `/srv/qubes-lab/repos/xen` `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`)
- **Files:** `xen/arch/x86/desc.c:1-108` (0 functions, static boot GDT/GDTR definitions) and `xen/arch/x86/dmi_scan.c:1-807` (19 functions, all `built=yes`, no Qubes patches, no historical XSAs in `xsa-history.tsv`); total 915 lines, 19 functions
- **Initial class:** `BOOT`
- **Final class:** `BOOT` (`0` class changes)

## Counts

- **Total functions:** 19
- **`clean`:** 0
- **`lead`:** 2 (0 security, 2 boot/firmware-only memory-safety `code-note` leads)
- **`unreachable`:** 17 (all `BOOT` / firmware-only `__init` functions)
- **`not-built`:** 0
- **Leads filed:** 2 (`X44-0328-01` and `X44-0328-02`, both `code-note`, `defect: low`, `trigger under Qubes defaults: low`)
- **Class changes:** 0

## Gate verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0328 LEDGER.tsv` -> `OK X44-0328 rows=19` (exit code 0)

## Findings overview

- **Class check:** Every function in `xen/arch/x86/dmi_scan.c` is `__init` and compiled into `arch/x86/dmi_scan.init.o` (build-verified zero non-init `.text`/`.data`/`.bss`). All 6 external entry points and 13 static helpers run strictly during UEFI pre-boot or `__start_xen()` (`xen/arch/x86/setup.c:1476-2225`) before `init_done()` zeroes and unmaps `.init` and unpauses dom0. `xen/arch/x86/desc.c` has 0 functions and verified descriptor bits (`PER_CPU_SELECTOR` DPL=0, Ring 0/3 `XEN_MSR_STAR` SYSCALL/SYSRET alignment, `boot_compat_gdt` compiled out because `CONFIG_PV32` is unset).
- **Leads (both `code-note`, non-security):**
  1. `X44-0328-01` (`xen/arch/x86/dmi_scan.c:123`, `bt_ioremap`): 32-bit unsigned addition `offs + len` overflows before `PFN_UP()` on malformed SMBIOSv3 `max_size > UINT32_MAX - offs`, under-mapping the table to 0 or 1 page while `dmi_table()` scans up to `len` bytes; `len == 0` on page-aligned `addr > MB(1)` also returns a non-NULL unmapped pointer (`__vmap` with `granularity=0`), and `addr + len <= MB(1)` wraps in 64-bit arithmetic. Present identically in `r43` and upstream `4.23-dev`.
  2. `X44-0328-02` (`xen/arch/x86/dmi_scan.c:461`, `dmi_save_ident`): indexes `d[string]` (offsets 4/5/6/8 from `dmi_decode()`) without checking `dm->length > string` (and `dmi_table()` does not reject `dm->length < sizeof(struct dmi_header)`), allowing an out-of-bounds read up to 5 bytes past `buf + len` (potentially faulting on the unmapped vmap guard page at boot) on truncated firmware Type 0/1/2 SMBIOS structures. Present identically in `r43` and upstream `4.23-dev`.

## Model record

From session transcript `/root/.omo/agent/sessions/--srv-lanes-XF44-0328--/2026-12-21T07-22-45-791Z_01a2977b-3c9f-7fc6-97cd-c336e33432c4.jsonl`:

- **Input inspection, caller/class verification, line-by-line review, upstream/`r43`/`xsa-history`/tracker/`xenidx.py` duplicate and variant checks, and deliverable authoring:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- **Refusal fallbacks:** none
