# Audit Summary — Q44-G-0035

- **Chunk:** `Q44-G-0035` (`r44`, class `G`, `qubes-core-qrexec/libqrexec/exec.c:1-774`, 774 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`)
- **Comparison tree (`r43`):** Identical to `r44` across all 18 functions except line 227 (`fix_fds`: `_exit(125)` -> `_exit(QREXEC_EXIT_PROBLEM)`).

## Function Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 18 |
| `clean` | 15 |
| `lead` | 1 |
| `unreachable` | 2 |
| `not-built` | 0 |

Unreachable functions (0 callers in Qubes OS `r44` and `r43`, exported in `libqrexec-utils.so.4`):
- `load_service_config` (`exec.c:510-518`, deprecated; contains known CWE-590 invalid `free(user)` on `char **user`, already tracked in tracker Advisory 16)
- `execute_qubes_rpc_command` (`exec.c:659-675`, convenience wrapper superseded by `parse_qubes_rpc_command` + `load_service_config_v2` + `execute_parsed_qubes_rpc_command`)

## Leads Grouped by Confidence

### High (0)
None.

### Medium (0)
None.

### Low (1)
- **LEAD Q44-G-0035-01** (`qubes-core-qrexec/libqrexec/exec.c:723`, `qubes_tcp_connect`): Non-canonical IPv4/IPv6 host parsing via glibc `getaddrinfo(..., AI_NUMERICHOST)` accepts octal/hex/short/integer IPv4 (`0177.0.0.1`, `127.1`, `0x7f000001`, `2130706433`), IPv4-mapped IPv6 (`::ffff:127.0.0.1`), and non-RFC-5952 IPv6 spellings, bypassing exact-string qrexec policy deny rules on opt-in bare `/dev/tcp` symlink services (not triggered under Qubes OS defaults; also present in `r43`; new vs. `history.tsv` and tracker).

## Ledger Gate
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0035 LEDGER.tsv` -> `OK Q44-G-0035 rows=18` (exit `0`).
