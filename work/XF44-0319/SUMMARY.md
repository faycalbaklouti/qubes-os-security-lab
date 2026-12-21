# Summary — XF44-0319 (Chunk X44-0319)

- **Chunk:** `X44-0319` | tree `r44` | class `BOOT` | 664 lines | 14 functions (`xen/arch/x86/boot/reloc.c:1-381`, `xen/arch/x86/boot/trampoline.S:1-283`)
- **Upstream sync check:** Both files in `r44` are identical to newest upstream `HEAD` (`119f9b8f47` in `/srv/qubes-lab/repos/xen` on `aws`). `r43` differences were also reviewed (`reloc.c` `memctx` refactor and `trampoline.S` `entry_SIPI16` / `trampoline_perm_end` cleanup).

## Counts

| Metric | Count |
|---|---:|
| Total functions | 14 |
| `unreachable` | 13 |
| `not-built` | 1 (`pvh_info_reloc`, `!CONFIG_XEN_GUEST` -> `!CONFIG_PVH_GUEST`) |
| `clean` | 0 |
| `lead` | 0 |
| Security leads | 0 |
| Code-note leads | 0 |
| Class changes | 0 (all 14 remain `BOOT`) |

## Verification

- `ledger_check.py X44-0319 LEDGER.tsv`: `OK X44-0319 rows=14` (exit 0).
- `LEDGER.times`: 14 UTC timestamped entries recorded alongside each row.
- Every function's callers and XSM / memory-protection gates were checked via `xenidx.py callers` and source grep across `r44/xen/` (`head.S`, `smpboot.c`, `platform_hypercall.c`, `sysctl.c`, `core_parking.c`, `pv/shim.c`, `setup.c`, `mm.c`, `x86_64/mm.c`, `xsm/dummy.h`, `xen.lds.S`, `cmdline.c`, `efi/efi-boot.h`).
- XSA history checked (`xsa-history.tsv`: `XSA-254` commit `7c508612f7a5` on `trampoline.S`, and upstream follow-up `a44d982b14`).

## Models Used (from session transcript)

- Source review, caller/class verification, and deliverable generation (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; all assistant messages in session transcript, no fallback switches).
