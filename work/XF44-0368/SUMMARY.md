# Summary for XF44-0368 (`X44-0368`)

- **Chunk:** `X44-0368` | tree `r44` | original class `BOOT` | `xen/crypto/rijndael.c:1-1283` (1,283 lines, 8 functions)
- **Upstream / cross-tree check:** `xen/crypto/rijndael.c` is byte-identical across `r43`, `r44`, and upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, 4.23-unstable). No Qubes patches touch it and `xsa-history.tsv` has no entries for it.

## Counts

| Metric | Count |
|---|---:|
| Functions in chunk | 8 |
| `clean` | 0 |
| `lead` | 0 |
| `unreachable` (dom0 only) | 2 |
| `not-built` | 6 |
| Leads (security) | 0 |
| Leads (`code-note`) | 0 |
| Class changes total | 2 (`BOOT -> D0`: `rijndaelKeySetupEnc`, `rijndaelEncrypt`) |
| Functions moved to `G` | 0 |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0368 LEDGER.tsv`: `OK X44-0368 rows=8` (exit 0).
- Caller trace across `r44` (`xenidx.py callers` + full-tree `grep` over `xen/`, including macros in `xen/include/crypto/vmac.h`, `xen/crypto/vmac.c`, `xen/arch/x86/tboot.c`, `xen/arch/x86/acpi/power.c`, `xen/arch/x86/acpi/wakeup_prot.S`, `xen/arch/x86/shutdown.c`, `xen/arch/x86/platform_hypercall.c`, and `xen/include/xsm/dummy.h`).
- Independent FIPS-197 verification of all 10 lookup tables (`Te0..Te4`, `Td0..Td4`) and `rcon` in `xen/crypto/rijndael.c`: 0 mismatches.
- `xen/.config` confirmed `CONFIG_TBOOT=y`, `CONFIG_CRYPTO=y`, `# CONFIG_XSM is not set`; `NEED_RIJNDAEL_DECRYPT` and `NEED_RIJNDAEL_WRAPPERS` are undefined across the tree.

## Model record (from session transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0368--/2026-12-21T07-58-21-118Z_01a2979b-d1be-734e-a611-aa989d5d302c.jsonl` (`lane.conf`: `ai-gateway/gemini/gemini-4-neon xhigh`).

| Step | Model |
|---|---|
| Setup, metadata and upstream checks | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Class check and caller graph trace | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Source audit of all 8 functions and lookup tables | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing `LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `SUMMARY.md`, `STATUS` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Refusal fallbacks used | None |

No proof folders for publishing, no judge queue items, and no external actions were created.
