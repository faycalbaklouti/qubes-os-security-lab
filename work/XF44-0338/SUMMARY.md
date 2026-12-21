# Summary: XF44-0338 (Chunk X44-0338)

- Chunk: `X44-0338` | tree `r44` | class `BOOT` | `xen/arch/x86/pv/dom0_build.c:1-1107` (1,107 lines)
- Functions reviewed: 7
- Verdicts:
  - `unreachable`: 7
  - `clean`: 0
  - `lead`: 0
  - `not-built`: 0
- Leads: 0 (0 security, 0 `code-note`)
- Class changes: 0 (all 7 functions verified as `BOOT`)
- Ledger gate: `python3 /srv/lanes/xenwave/ledger_check.py X44-0338 LEDGER.tsv` -> `OK X44-0338 rows=7` (exit 0)

## Notes

- Verified via `xenidx.py callers` and repository-wide `grep` across `trees/r44` that all 7 functions are `__init` and reachable only from `__start_xen() -> create_dom0() -> construct_dom0() -> dom0_construct_pv()` before dom0 unpauses or any guest exists, with `.init` zeroed, unmapped, and freed in `init_done()` (`xen/arch/x86/setup.c:847-870`).
- Checked `CONFIG_PV_SHIM`, `CONFIG_PV32`, and `CONFIG_SHADOW_PAGING` in `trees/r44/xen/.config` (all unset in Qubes), inspected XSA history (`XSA-55`, `XSA-243`, `XSA-494`), and diffed against `r43` and upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` at `119f9b8f47`).
- No clear memory-safety bugs (`code-note`) were found across any of the 7 functions.

## Models used (from session transcript)

- Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0338--/2026-12-21T07-34-04-087Z_01a29785-9636-7892-978b-75408a178f59.jsonl`
- Class check, source review, upstream/XSA duplicate check, ledger generation, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; no refusal fallback occurred).
