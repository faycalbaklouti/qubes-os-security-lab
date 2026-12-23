# Audit Summary: Q44-G-0068

- **Chunk:** `Q44-G-0068` (`r44`, class `G`, 631 lines, group `G05 linux-utils`)
- **Files audited:**
  - `qubes-linux-utils/qrexec-lib/parse-integer.c:1-36` (`qubes_pure_parse_nonneg_ll`)
  - `qubes-linux-utils/qrexec-lib/pure.h:1-308` (`qubes_pure_buffer_init_from_nul_terminated_string`)
  - `qubes-linux-utils/qrexec-lib/qube-name.c:1-70` (`qubes_pure_is_valid_qube_name`)
  - `qubes-linux-utils/qrexec-lib/unicode-allowlist-table.c:1-217` (`<file-data>`)
- **`r43` parity:** All 4 files are byte-for-byte identical in `r43` and `r44`.
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0068 LEDGER.tsv` -> `OK Q44-G-0068 rows=4` (exit 0)

## Counts
- Total functions / blocks: `4`
- `clean`: `4`
- `lead`: `0`
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence
- High: `0`
- Medium: `0`
- Low: `0`

No security leads were identified under the Qubes OS cross-boundary threat model.

## Non-Security Observations Recorded in CHECKLIST.md
- `qube-name.c:55-68` does not reject `"Dom0"`, whereas `qubes-core-admin/qubes/vm/__init__.py:88` reserves both `"Domain-0"` and `"Dom0"`. Neither `r44` caller (`vm-log.c:311`, `xside.c:4807`) accepts untrusted guest-supplied VM names, and `qubesd` rejects creating a VM named `"Dom0"`.
- `unicode-allowlist-table.c` (115,608 Unicode 15.0 scalar values, clean on all control/bidi/combining/surrogate/noncharacter/space checks) inherits three minor defense-in-depth hardening gaps from `unicode-generator.c`: 4 `Default_Ignorable_Code_Point` Hangul fillers (`U+115F`, `U+1160`, `U+3164`, `U+FFA0`), 2 `Emoji_Presentation` math squares (`U+25FD`, `U+25FE`), and 107 `USCRIPT_COMMON` punctuation/symbol characters whose `Script_Extensions` belong exclusively to disallowed scripts. None carries a demonstrated cross-boundary security impact under Qubes OS defaults.
- `pure.h:40-41` has a Windows/MinGW-only GCC macro typo (`QUBES_EXPORT` defined twice with single-parenthesis `__attribute__(...)`), never compiled on Linux; `pure.h:207-208` docstrings for `qubes_pure_sanitize_string_safe_for_display` describe `max_line_length` as input length while `unicode.c:331-368` safely enforces it as output buffer size including NUL.
