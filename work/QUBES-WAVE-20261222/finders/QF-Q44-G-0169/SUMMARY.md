# Audit Summary — Chunk Q44-G-0169

- **Chunk:** `Q44-G-0169` (`r44`, class `G`, 889 lines)
- **File:** `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1-889`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0169 LEDGER.tsv` -> `OK Q44-G-0169 rows=49` (exit `0`)

## Function Counts

| Category | Count |
|---|---|
| Total functions | 49 |
| `clean` | 35 |
| `lead` | 10 (covering 5 distinct leads) |
| `unreachable` | 4 |
| `not-built` | 0 |

Unreachable functions (4): `ArgCallback.__call__`, `NoneCallback.__call__`, `SExprValidator.__call__` (inside `if TYPE_CHECKING:`), and `GpgServer.sanitize_key_desc` (dead legacy helper with zero callers).

## Leads Grouped by Confidence

### High confidence (3)
- **LEAD Q44-G-0169-01** (`splitgpg2/__init__.py:816`, functions `command_SIGKEY`, `command_SETKEY`, `setkeydesc`): Missing OpenPGP key-usage capability enforcement allows a client qube to obtain valid RSA signatures via `SETKEY` + `PKDECRYPT` without the `PKSIGN` prompt. *Duplicate check:* already reported (`QubesOS/qubes-issues#11366`, PR `QubesOS/qubes-app-linux-split-gpg2#43`, `ADV:58`), unfixed in `r44`.
- **LEAD Q44-G-0169-03** (`splitgpg2/__init__.py:436`, functions `run`, `close`): `run()` keeps dispatching pipelined client commands from `client_reader._buffer` after `close()`/`close_on_filtered_error()`, allowing rejected sessions to spawn VaultVM `notify-send`/`zenity` dialogs, touch approval timestamps, and run `gpg --list-secret-keys`. *Duplicate check:* tracked in `ADV:14` (`patches/qubes-app-linux-split-gpg2.patch`), not sent upstream / unfixed in `r44`.
- **LEAD Q44-G-0169-04** (`splitgpg2/__init__.py:647`, functions `client_write`, `handle_command`): Missing `client_writer.drain()` backpressure lets a non-reading client qube exhaust VaultVM server memory via unbounded asyncio write buffering. *Duplicate check:* tracked in `ADV:14` (`patches/qubes-app-linux-split-gpg2.patch`), not sent upstream / unfixed in `r44`.

### Medium confidence (1)
- **LEAD Q44-G-0169-02** (`splitgpg2/__init__.py:424`, functions `load_config`, `setup_subkey_keyring`): **NEW.** Default `qubes-auto-keyring` staleness check compares only top-level `os.stat(source_keyring_dir).st_mtime`, missing secret-subkey deletions and passphrase changes inside `private-keys-v1.d/` (and `public-keys.d/`), so untrusted client qubes retain access to deleted or unprotected subkeys; `setup_subkey_keyring()` also runs an unlocked destructive `shutil.rmtree`/`mkdir` rebuild without stopping/reloading the running `gpg-agent` and closes `importer` pipes prematurely while ignoring export/import failures.

### Low confidence (1)
- **LEAD Q44-G-0169-05** (`splitgpg2/__init__.py:793`, function `command_GENKEY`): Under opt-in (unsupported) `allow_keygen = yes`, missing duplicate tracking on `--timestamp=` permits QSB-124-sibling line expansion past `MAX_LINE_LENGTH` (halted before `gpg-agent` by `raise AssertionError` in `agent_write:1090`), and `GENKEY` lacks `request_timer` confirmation. *Duplicate check:* duplicate `--timestamp=` tracked in `p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch`, not sent upstream / unfixed in `r44`.

## Non-Security Functional Notes Recorded in Ledger / Checklist
- `GpgServer.estream_unescape.map_back` (`splitgpg2/__init__.py:873`): `char[1:2]` slices only one hex nibble instead of two (`char[1:3]`), garbling `\xHH`-escaped characters (such as `:`) in local VaultVM UIDs shown in `pinentry` (local VaultVM keyring data only; already in `ADV:14`).
- `GpgServer.setkeydesc` (`splitgpg2/__init__.py:839–849`): long local VaultVM UIDs expand past `MAX_LINE_LENGTH` in `percent_plus_escape` and trip `AssertionError` in `agent_write:1090` (usability bug; already in `ADV:14`).
