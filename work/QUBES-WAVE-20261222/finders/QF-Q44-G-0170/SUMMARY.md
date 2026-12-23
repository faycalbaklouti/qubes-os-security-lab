# Summary — Chunk Q44-G-0170

- **Chunk:** `Q44-G-0170` (`r44`, class `G`)
- **Scope:** `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:890-1533` (644 lines, upstream tag `v1.1.17`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0170 LEDGER.tsv` -> `OK Q44-G-0170 rows=40` (exit 0)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 40
- **clean:** 36
- **lead:** 4 (`GpgServer.command_PKDECRYPT`, `GpgServer.command_PKSIGN`, `GpgServer.handle_agent_response`, `GpgServer.inquire_command_D_KEYGEN.check_curve_flags`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`: 3 distinct leads across 4 lead function rows)

### High confidence (3)
1. **LEAD Q44-G-0170-01** (`splitgpg2/__init__.py:950`, `command_PKDECRYPT` & `command_PKSIGN`): Missing OpenPGP key-usage capability enforcement on `gpg-agent`'s shared `SETKEY`/`SIGKEY` active key slot allows an untrusted frontend AppVM to obtain valid RSA signatures via `PKDECRYPT` (bypassing `pksign_autoaccept = no` under `pkdecrypt_autoaccept`, or misrepresenting signing as `PKDECRYPT` in the VaultVM prompt) and allows `PKSIGN` on encryption-only RSA subkeys. **Duplicate status:** already reported upstream (`QubesOS/qubes-issues#11366`, open PR `QubesOS/qubes-app-linux-split-gpg2#43`, tracker `ADV:58`), still unfixed in `r44` `v1.1.17`.
2. **LEAD Q44-G-0170-02** (`splitgpg2/__init__.py:1283`, `inquire_command_D_KEYGEN.check_curve_flags`): Early `return` when `untrusted_flags == [b'nocomp']` skips the `known_eddsa_curves`/`known_safeecdh_curves`/`known_other_curves` allowlist and Edwards compression checks during opt-in `allow_keygen = yes`, forwarding arbitrary curve bytes to VaultVM `gpg-agent`. **Duplicate status:** already recorded in tracker (`ADV:14`, patched in `d4a4e81`), not sent upstream and still unfixed in `r44` `v1.1.17`.
3. **LEAD Q44-G-0170-03** (`splitgpg2/__init__.py:1117`, `handle_agent_response`): Never awaits `self.client_writer.drain()` when writing `D`/`S`/`OK`/`ERR` responses to `client_writer` (despite `open_stdinout_connection` wiring `StdoutWriterProtocol`), allowing a non-reading frontend AppVM under default `qubes.Gpg2` config to grow VaultVM `splitgpg2` memory without bound until OOM. **Duplicate status:** already recorded in tracker (`ADV:14`, patched in `d4a4e81`), not sent upstream and still unfixed in `r44` `v1.1.17`.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Notable Clean / Non-Security Observations
- **QSB-124 verification (`unescape_D:1358-1370`, `agent_write:1088-1095`):** Confirmed that `v1.1.17` strictly rejects unescaped/non-hex `%` sequences in `unescape_D` and enforces `len(data) <= MAX_LINE_LENGTH` (1000) via explicit `raise AssertionError` in `agent_write`, blocking Assuan line-splitting.
- **`_parse_sexpr` fail-closed quirks (`splitgpg2/__init__.py:1413,1425,1432,1437`):** `nesting > 20` is checked on `)` rather than `(` and sibling parsing recurses linearly (so ~980 tokens raise `RecursionError`, caught cleanly by `handle_inquire` closing only the client's own process without contacting `gpg-agent`); `0x40` range typo and `[0-9a-zA-Z-_]` character-range typo both fail closed.
