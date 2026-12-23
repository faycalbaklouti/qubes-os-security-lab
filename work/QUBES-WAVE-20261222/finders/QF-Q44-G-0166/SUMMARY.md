# Audit Summary: Chunk `Q44-G-0166`

- **Chunk:** `Q44-G-0166` (`tree r44`, class `G`, 639 lines)
- **Files audited (`qubes-app-linux-split-gpg` v2.0.89):**
  - `qubes-app-linux-split-gpg/src/gpg-common.h:1-383` (`<header-defs>`)
  - `qubes-app-linux-split-gpg/src/gpg-list-options.c:1-256` (12 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0166 LEDGER.tsv` -> `OK Q44-G-0166 rows=13` (exit 0)

## Exact Counts

| Metric | Count |
|---|---:|
| Total functions / blocks in chunk | 13 |
| `clean` (`LEDGER.tsv`) | 12 |
| `lead` (`LEDGER.tsv`) | 1 (`<header-defs>` in `src/gpg-common.h:1-383`) |
| `unreachable` (`LEDGER.tsv`) | 0 |
| `not-built` (`LEDGER.tsv`) | 0 |
| Distinct leads in `FINDINGS.md` | 2 |

## Leads Grouped by Confidence

### High (1)
- **`LEAD Q44-G-0166-01`** (`qubes-app-linux-split-gpg/src/gpg-common.h:209`): `gpg_allowed_options` permits `opt_trusted_key` (`--trusted-key`), letting a compromised frontend qube with `qubes.Gpg` access persistently mark any existing vault keyring key as `TRUST_ULTIMATE` in `~/.gnupg/trustdb.gpg` for all clients across reboots. **Status:** Duplicate of open upstream issue `QubesOS/qubes-issues#11398` and open PR `QubesOS/qubes-app-linux-split-gpg#125` (tracker `ADV:07`); still unpatched in `r44` v2.0.89.

### Medium (1)
- **`LEAD Q44-G-0166-02`** (`qubes-app-linux-split-gpg/src/gpg-common.h:208`): `gpg_allowed_options` permits `opt_trust_model` (`--trust-model`) with no value restriction in `gpg-common.c`, letting a frontend qube create `~/.gnupg/tofu.db` (`tofu`/`tofu+pgp`) or overwrite the trust model stored in VaultVM `trustdb.gpg` (`classic`/`pgp`) for subsequent client requests. **Status:** Already recorded in tracker `ADV:07` and `work/SPLIT-GPG-11398-PR/notes/trust-model-note.md` (deliberately deferred from PR `#125` because trust elevation was not demonstrated and restricting `classic`/`pgp` may affect clients); still unpatched in `r44` v2.0.89.

### Low (0)
- None.

## Notes
- All 12 functions in `src/gpg-list-options.c` (`buf_assert_invariants`, `buf_consume`, `buf_put`, `buf_putc`, `is_delim`, `buf_consume_delims`, `consume_subpacket_number`, `consume_subpackets_argument`, `read_option`, `find_option`, `fixup_option_list`, `sanitize_option_list`) were verified clean against memory safety, assertion soundness, parser differentials, termination, and escaping checks.
- All 95 allowed long options and 16 short options in `src/gpg-common.h` matched `gpg (GnuPG) 2.4.4` argument arity (`has_arg`) with zero mismatches; historical QSB-071 and QSB-084 protections remain intact.
- `/srv/lanes/qubeswave/trees/r43/` does not contain `qubes-app-linux-split-gpg` (`r43-delta.tsv` has 0 entries for this repo). Cross-repo checks via `qubesidx.py` confirmed `qubes-app-linux-split-gpg2` does not share these CLI option-filtering leads.
