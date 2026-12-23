# Audit Summary: QC-02 (`calib/QC-02/splitgpg2/__init__.py:642-1518`)

- **Chunk:** `QC-02` (`calib/QC-02/splitgpg2/__init__.py:642-1518`, 877 lines, `qubes-app-linux-split-gpg2`)
- **Mode:** Blind calibration isolation (`--base /srv/lanes/qubeswave/calib`; no access to `trees/`, `history.tsv`, `ref/`, or `qubesidx.py`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py --base /srv/lanes/qubeswave/calib QC-02 LEDGER.tsv` -> `OK QC-02 rows=51` (exit `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** `51`
- **`clean`:** `36`
- **`lead`:** `14` (mapping to `6` distinct security leads in `FINDINGS.md`)
- **`unreachable`:** `1` (`GpgServer.sanitize_key_desc`, lines `686-703`)
- **`not-built`:** `0`

## Security Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (3)
1. **LEAD QC-02-01** (`calib/QC-02/splitgpg2/__init__.py:1344`, plus `646-653`, `1083-1086`, `1328-1365`): Assuan line-length expansion and unescaped NUL in `inquire_command_D`/`escape_D` overflow `ASSUAN_LINELENGTH`, enabling Assuan line splitting / command injection or protocol desynchronization (reachable under defaults via `PKDECRYPT` -> `CIPHERTEXT`, and without prompts on the unrestricted socket when `allow_keygen=yes` via LEAD QC-02-03).
2. **LEAD QC-02-02** (`calib/QC-02/splitgpg2/__init__.py:945`, plus `806-814`, `816-851`, `886-932`, `976-987`): Missing OpenPGP key-capability enforcement (`BaseKeyInfo.capabilities` is populated in `update_keygrip_map` but never checked) turns RSA signing subkeys into a raw RSA `PKDECRYPT` signing oracle under the default 300s `PKDECRYPT` auto-accept timer, bypassing mandatory `PKSIGN` user confirmation (and permitting cross-usage on all key types).
3. **LEAD QC-02-03** (`calib/QC-02/splitgpg2/__init__.py:1274`): Early return on `[b'nocomp']` in `inquire_command_D_KEYGEN` (`check_curve_flags`) bypasses the ECC curve allowlist, permitting weak/arbitrary curves and arbitrary attacker bytes on the unrestricted `S.gpg-agent` socket with zero user prompts when `allow_keygen=yes`.

### Medium Confidence (3)
4. **LEAD QC-02-04** (`calib/QC-02/splitgpg2/__init__.py:786`, plus `1041-1067`, `1083-1086`): Missing duplicate guard for `--timestamp=` in `command_GENKEY` allows 76 repeated 12-byte flags to expand to >2100 bytes past `ASSUAN_LINELENGTH` on the unrestricted `gpg-agent` socket (`allow_keygen=yes`), desynchronizing Assuan responses.
5. **LEAD QC-02-05** (`calib/QC-02/splitgpg2/__init__.py:1094`, plus `1046-1067`): `handle_agent_response` deadlocks indefinitely in `while await agent_reader.read(1024): pass` when a client disconnects mid-response (`KEYINFO --list` / `HAVEKEY --list`) causing `BrokenPipeError` without closing the agent sockets, permanently leaking `split-gpg2` processes and two `gpg-agent` connections per aborted request for persistent VaultVM DoS.
6. **LEAD QC-02-06** (`calib/QC-02/splitgpg2/__init__.py:642`): `client_write` buffers responses synchronously via `client_writer.write()` without `drain()` backpressure, allowing a non-reading client on a single connection to grow VaultVM heap unboundedly until OOM.

### Low Confidence (0)
- None.

## Notable Non-Security Functional Bugs Documented
- `GpgServer.estream_unescape:868`: `int(char[1:2], 16)` slices 1 hex digit instead of 2 (`char[1:3]`), corrupting `\xNN` escapes in local VaultVM UIDs (no untrusted input reaches it).
- `GpgServer._parse_sexpr:1398,1409,1417`: nesting limit `nesting > 20` is checked on `')'` instead of `'('` (causing `RecursionError` caught cleanly by `handle_inquire` on ~990 `'('` bytes); `0x30..0x40` includes `:`..`@` (rejected by `sanitize_int`); `[0-9a-zA-Z-_]` denotes ASCII `Z[\]^_` instead of literal `-` (harmless under exact allowlists).
