# Audit Summary — Q44-G-0069

- **Chunk:** `Q44-G-0069` (`r44`, class `G`, `qubes-linux-utils/qrexec-lib/unicode.c:1-368`)
- **r43 comparison:** `qubes-linux-utils/qrexec-lib/unicode.c`, `pure.h`, `unicode-allowlist-table.c`, `unicode-generator.c`, and `Makefile` are identical between `r43` and `r44`.
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 11 |
| `clean` | 11 |
| `lead` | 0 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High:** 0
- **Medium:** 0
- **Low:** 0

## Non-Security Notes

- Two minor functional/API-contract items in `qubes_pure_sanitize_string_safe_for_display` (`unicode.c:355` conservative `>=` truncation on exact-fit multi-byte UTF-8; `unicode.c:341` / `pure.h:207` undocumented NUL-termination requirement satisfied by sole in-tree caller `vm-log.c:237,261`) were verified as non-exploitable under Qubes OS defaults and already tracked in `ADV:50-LOW`.
